import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/pump_ambient.dart';

/// O roteador precisa sobreviver à entrada e à saída.
///
/// **O bug que estes casos travam.** O `appRouterProvider` observava
/// `isSignedInProvider` e construía um `GoRouter` novo a cada mudança de
/// sessão. Trocar o `routerConfig` do `MaterialApp.router` descarta a pilha de
/// navegação inteira e recomeça em [Routes.home] — a tela em uso é desmontada
/// no meio do que estava fazendo.
///
/// O estrago real apareceu no cadastro do clube: ele abria a sessão **antes**
/// de criar o clube, a sessão nova reconstruía o roteador, e o formulário sumia
/// com a chamada ainda em voo. O `if (mounted)` engolia o resultado, então nem
/// o erro aparecia: o cadastro falhava em silêncio e a pessoa aterrissava numa
/// sessão sem clube — onde a `NoClubView` apagava a conta recém-criada.
///
/// **O cadastro por convite não fez o risco sumir, só mudou de tela.** Quem
/// abre a sessão no meio do envio agora é `/criar-conta`, e é lá que o caso
/// abaixo mora.
///
/// **Por que nenhum teste pegava.** Todo teste de tela monta o roteador de
/// mentira do `pump_app.dart`. O de produção nunca era montado, e é só nele
/// que o defeito existe. Por isso estes casos montam o `appRouterProvider`.

/// Sessão mínima: o que se afirma é só que existe uma.
Session _sessao() => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: const User(
    id: '00000000-0000-0000-0000-000000000001',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-07-31T00:00:00Z',
  ),
);

/// Autenticação de mentira com o interruptor na mão do teste.
class _FakeAuth implements AuthRepository {
  final _controller = StreamController<AuthState>.broadcast();

  Session? _session;

  @override
  Stream<AuthState> get changes => _controller.stream;

  @override
  Session? get currentSession => _session;

  @override
  bool get mustChangePassword => false;

  /// Whether the account carries the platform admin flag.
  bool isAdmin = false;

  @override
  bool get isPlatformAdmin => isAdmin;

  @override
  bool get isMember => false;

  /// Abre a sessão e avisa, como o `signUp` do Supabase faz.
  void entrar() {
    _session = _sessao();
    _controller.add(AuthState(AuthChangeEvent.signedIn, _session));
  }

  void sair() {
    _session = null;
    _controller.add(const AuthState(AuthChangeEvent.signedOut, null));
  }

  Future<void> dispose() => _controller.close();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Repositório do aceite do convite: a prévia é válida, e o aceite falha —
/// **depois** de a sessão já ter sido aberta pelo `signUp`.
///
/// É onde o bug mora agora. Antes era o cadastro do clube que abria a sessão no
/// meio do envio; com o convite, quem a abre é esta tela.
class _ClubRepositoryQueFalha implements ClubRepository {
  int chamadas = 0;

  @override
  Future<Result<InvitePreview>> invitePreview(String code) async => const Result<InvitePreview>.success(
    InvitePreview(status: InviteStatus.valid, kind: InviteKind.founder),
  );

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) async {
    chamadas++;
    return const Result<void>.failure(NetworkFailure());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_FakeAuth auth, {ClubRepository? clubRepository}) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      if (clubRepository != null) ...[
        clubRepositoryProvider.overrideWithValue(clubRepository),
        acceptInviteProvider.overrideWithValue(
          AcceptInvite(
            clubRepository,
            // O `signUp` do aceite: abre a sessão no meio do envio. É esta
            // emissão que reconstruía o roteador e desmontava o formulário.
            ({required username, required password}) async {
              auth.entrar();
              return const Result<void>.success(null);
            },
          ),
        ),
      ],
    ],
  );
  // A ordem importa: `addTearDown` roda ao contrário do registro, e fechar o
  // fluxo antes de descartar o container deixa o `close()` pendurado — o
  // Riverpod ainda está inscrito, e o teste estoura por tempo esgotado.
  addTearDown(auth.dispose);
  addTearDown(container.dispose);
  return container;
}

/// Monta o aplicativo com o **roteador de produção**.
Future<void> _pumpApp(
  WidgetTester tester,
  ProviderContainer container, {
  Size size = const Size(360, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        routerConfig: container.read(appRouterProvider),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  await pumpAmbient(tester);
}

String _location(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

/// Preenche o aceite do convite.
Future<void> _preencherConvite(WidgetTester tester) async {
  Future<void> escrever(Key campo, String valor) async {
    await tester.ensureVisible(find.byKey(campo));
    await tester.enterText(find.byKey(campo), valor);
  }

  await escrever(InviteKeys.nameField, 'Ana Souza');
  await escrever(InviteKeys.phoneField, '69999990001');
  await escrever(InviteKeys.passwordField, 'reuniao2026');
  await escrever(InviteKeys.confirmationField, 'reuniao2026');
  await tester.pumpAndSettle();
}

/// Dá tempo de a emissão do fluxo de autenticação chegar ao provider.
Future<void> _propagar() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('o roteador não é recriado', () {
    test('entrar mantém a mesma instância', () async {
      final auth = _FakeAuth();
      final container = _container(auth);

      expect(container.read(isSignedInProvider), isFalse);
      final primeiro = container.read(appRouterProvider);
      // O fluxo é de difusão: emitir antes de o roteador se inscrever perderia
      // o evento, e o teste passaria por engano.
      await _propagar();

      auth.entrar();
      await _propagar();

      expect(container.read(isSignedInProvider), isTrue);
      expect(identical(container.read(appRouterProvider), primeiro), isTrue);
    });

    test('sair mantém a mesma instância', () async {
      final auth = _FakeAuth()..entrar();
      final container = _container(auth);

      expect(container.read(isSignedInProvider), isTrue);
      final primeiro = container.read(appRouterProvider);
      await _propagar();

      auth.sair();
      await _propagar();

      expect(container.read(isSignedInProvider), isFalse);
      expect(identical(container.read(appRouterProvider), primeiro), isTrue);
    });
  });

  group('a sessão continua reavaliando o redirecionamento', () {
    testWidgets('sem sessão, a raiz mostra a entrada', (tester) async {
      final container = _container(_FakeAuth());
      await _pumpApp(tester, container);

      expect(_location(container.read(appRouterProvider)), Routes.home);
      // Localiza pelo campo de usuário — é a marca da tela de entrada.
      expect(find.byKey(LoginKeys.username), findsOneWidget);
    });

    testWidgets('entrar leva para o clube sem recriar o roteador', (
      tester,
    ) async {
      final auth = _FakeAuth();
      final container = _container(auth);
      await _pumpApp(tester, container);

      final router = container.read(appRouterProvider);
      expect(_location(router), Routes.home);

      auth.entrar();
      await pumpAmbient(tester);

      // O redirecionamento reagiu — que é o que o `refreshListenable` faz…
      // REQ-001: a Diretoria entra em Aprovações pendentes.
      expect(_location(router), Routes.pendingApprovals);
      // …e é o **mesmo** roteador que reagiu.
      expect(identical(container.read(appRouterProvider), router), isTrue);
    });

    testWidgets('the platform admin lands on the admin area after sign-in', (tester) async {
      final auth = _FakeAuth()..isAdmin = true;
      final container = _container(auth);
      await _pumpApp(tester, container);

      final router = container.read(appRouterProvider);
      auth.entrar();
      await pumpAmbient(tester);

      expect(_location(router), Routes.admin);
    });
  });

  group('o aceite do convite sobrevive à sessão que ele mesmo abre', () {
    testWidgets(
      'a sessão aberta no meio do envio não desmonta o formulário, e a falha '
      'do aceite aparece',
      (tester) async {
        final repositorio = _ClubRepositoryQueFalha();
        final auth = _FakeAuth();
        final container = _container(auth, clubRepository: repositorio);
        await _pumpApp(tester, container);

        final router = container.read(appRouterProvider);
        router.go('${Routes.invite}?convite=LIONS-7K2MPX');
        await pumpAmbient(tester);

        await _preencherConvite(tester);
        await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
        await tester.tap(find.byKey(SubmitBarKeys.submit));
        await tester.pumpAndSettle();

        // A sessão foi mesmo aberta no meio: é a condição do bug.
        expect(container.read(isSignedInProvider), isTrue);
        // E o aceite chegou a ser tentado.
        expect(repositorio.chamadas, 1);

        // O formulário continua onde estava — antes, o roteador recriado
        // levava para `/clube` e a tela sumia.
        expect(_location(router), Routes.invite);
        expect(find.byKey(InviteKeys.nameField), findsOneWidget);

        // A falha é mostrada, em vez de engolida pelo `if (mounted)`.
        expect(find.text(const NetworkFailure().message), findsOneWidget);

        // E o que foi digitado continua lá.
        expect(find.text('Ana Souza'), findsOneWidget);
      },
    );
  });
}
