import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/config/url_strategy.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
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

  runApp(const ProviderScope(child: LionsClubPointsApp()));
}

class LionsClubPointsApp extends ConsumerWidget {
  const LionsClubPointsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
