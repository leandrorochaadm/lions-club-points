import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/config/url_strategy.dart';
import 'package:lions_club_points/core/data/pocketbase_client.dart';
import 'package:lions_club_points/core/observability/privacy.dart';
import 'package:lions_club_points/core/observability/privacy_storage.dart';
import 'package:lions_club_points/core/observability/sentry_policy.dart';
import 'package:lions_club_points/core/observability/sentry_telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // URLs sem `#`: o link do ranking é divulgado no WhatsApp e precisa ser
  // legível.
  configureUrlStrategy();

  // Locale fixo pt_BR: datas e plurais não seguem a configuração do aparelho.
  await initializeDateFormatting(Fmt.locale);

  // A chave publicável é pública por natureza: quem protege os dados é a RLS
  // no banco, não o segredo da chave.
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );

  // Criado antes da bifurcação do Sentry para valer com e sem ele.
  final pocketBase = await PocketBaseClient.create(AppConfig.pocketBaseUrl);
  final root = ProviderScope(
    overrides: [
      pocketBaseProvider.overrideWithValue(pocketBase),
      // As portas (publicar e garantir) nascem nulas para os testes e o demo; é
      // aqui que o app real passa a publicar o snapshot público.
      publicSnapshotPublisherProvider.overrideWith((ref) => ref.watch(publishPublicSnapshotProvider)),
      publicSnapshotEnsurerProvider.overrideWith((ref) => ref.watch(publishPublicSnapshotProvider)),
    ],
    child: const LionsClubPointsApp(),
  );

  // Quem optou por sair não tem nada inicializado — nem o Sentry, nem o
  // posthog-js, que o `web/index.html` já decidiu antes daqui. Desligar pelo
  // `beforeSend` não bastaria: a sessão e os breadcrumbs já teriam começado.
  // A sessão salva é conferida com o servidor antes da primeira tela.
  await PocketBaseClient.refreshSession(pocketBase);

  final off = optedOut(stored: readOptOut(), url: Uri.base);

  if (off || !AppConfig.isSentryEnabled) {
    runApp(root);
    return;
  }

  // Preenchido **antes** do `init` porque o `appRunner` já roda dentro dele: um
  // erro na primeira consulta precisa achar o hook pronto. A tag `screen` é a
  // única legível na web — o resto vem da pilha simbolicada.
  reportUnexpected = (error, stack) => unawaited(
    Sentry.captureException(
      error,
      stackTrace: stack,
      withScope: (scope) => scope.setTag(SentryTelemetry.screenTag, currentScreen),
    ),
  );

  // O `init` **envolve** o `runApp`, e não é adiado para depois do primeiro
  // quadro: é isso que dá zona guardada, `FlutterError.onError` e o começo da
  // sessão — as três coisas pelas quais o pacote foi escolhido. Adiar também
  // perderia todo erro de inicialização.
  await SentryFlutter.init(
    (options) {
      options.dsn = AppConfig.sentryDsn;
      // `pacote@versão` e o hash do commit — precisam bater byte a byte com o
      // que o `sentry_dart_plugin` usa ao subir os source maps, ou a pilha
      // continua minificada sem ninguém reclamar.
      options.release = AppConfig.sentryRelease;
      options.dist = AppConfig.commitSha;
      options.environment = AppConfig.environment;

      // O login deste sistema **é** o número de WhatsApp da pessoa.
      options.sendDefaultPii = false;

      // Breadcrumb se desliga na fonte, e não no filtro: a URL de uma consulta
      // ao PocketBase carrega o id do registro — num convite, o próprio código —
      // e o filtro, e a migalha de clique carrega o
      // rótulo do widget tocado — numa lista de presença, o nome do associado.
      // O `beforeBreadcrumb` pode não alcançar migalha automática, e na web
      // quem as gera é o SDK JavaScript injetado.
      options.recordHttpBreadcrumbs = false;
      options.enableUserInteractionBreadcrumbs = false;
      options.enablePrintBreadcrumbs = false;

      // A decisão mora em `sentry_policy.dart`, testada; aqui é só fiação.
      options.beforeSend = (event, hint) => filterEvent(event, screen: currentScreen);
      options.beforeBreadcrumb = (breadcrumb, hint) =>
          breadcrumb == null ? null : filterBreadcrumb(breadcrumb, screen: currentScreen);
    },
    appRunner: () => runApp(root),
  );
}

class LionsClubPointsApp extends ConsumerWidget {
  const LionsClubPointsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sem alguém observando, o provider nunca é criado: `identify` jamais é
    // chamado, a retenção fica vazia **sem erro nenhum**, e o painel continua
    // enchendo de evento anônimo parecendo saudável. Este é o único widget vivo
    // pela sessão inteira — o mesmo papel que o roteador já cumpre.
    ref.watch(telemetryIdentitySyncProvider);

    return MaterialApp.router(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(appRouterProvider),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Respeita a escala de fonte do sistema: o público é de idade mais
      // avançada e muitos usam a fonte ampliada. O limite superior existe só
      // para a lista de presença não quebrar por completo.
      builder: (context, child) {
        final scale = MediaQuery.textScalerOf(
          context,
        ).clamp(minScaleFactor: 1, maxScaleFactor: 2);
        return MediaQuery.withClampedTextScaling(
          minScaleFactor: scale.scale(1),
          maxScaleFactor: scale.scale(1),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
