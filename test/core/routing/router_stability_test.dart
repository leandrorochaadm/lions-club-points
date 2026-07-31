import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// O roteador precisa sobreviver à entrada e à saída.
///
/// **O bug que estes casos travam.** O `appRouterProvider` observava
/// `isSignedInProvider` e construía um `GoRouter` novo a cada mudança de
/// sessão. Trocar o `routerConfig` do `MaterialApp.router` descarta a pilha de
/// navegação inteira e recomeça em [Routes.home] — a tela em uso é desmontada
/// no meio do que estava fazendo.
///
/// O estrago real apareceu no cadastro do clube: `RegisterClub` abre a sessão
/// **antes** de criar o clube, a sessão nova reconstruía o roteador, e o
/// formulário sumia com a chamada ainda em voo. O `if (mounted)` engolia o
/// resultado, então nem o erro aparecia: o cadastro falhava em silêncio e a
/// pessoa aterrissava numa sessão sem clube — onde a `NoClubView` apagava a
/// conta recém-criada.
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

/// Repositório que recusa o cadastro — o passo que falha **depois** de a
/// sessão já ter sido aberta.
class _ClubRepositoryQueFalha implements ClubRepository {
  int chamadas = 0;

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
    required String presidentMemberName,
    required String secretaryMemberName,
    String? secretaryLogin,
  }) async {
    chamadas++;
    return const Result<ClubRegistration>.failure(NetworkFailure());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_FakeAuth auth, {ClubRepository? clubRepository}) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      if (clubRepository != null)
        registerClubProvider.overrideWithValue(
          RegisterClub(
            clubRepository,
            SlugGenerator(),
            // O `signUp` do cadastro: abre a sessão antes de tudo. É esta
            // emissão que reconstruía o roteador.
            ({required username, required password}) async {
              auth.entrar();
              return const Result<void>.success(null);
            },
            // A saída e a exclusão, chamadas quando o cadastro falha.
            () async => const Result<void>.success(null),
            () async => const Result<void>.success(null),
          ),
        ),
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
        theme: AppTheme.light(),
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
  await tester.pumpAndSettle();
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

Future<void> _preencherCadastro(WidgetTester tester) async {
  Future<void> escrever(Key campo, String valor) async {
    await tester.ensureVisible(find.byKey(campo));
    await tester.enterText(find.byKey(campo), valor);
  }

  await escrever(RegisterClubKeys.nameField, 'Lions Clube de Teste');
  await escrever(RegisterClubKeys.cnpjField, '11222333000181');
  await escrever(RegisterClubKeys.cityField, 'Ji-Paraná');
  await escrever(RegisterClubKeys.stateField, 'RO');
  await escrever(RegisterClubKeys.divisionField, 'A');
  await escrever(RegisterClubKeys.districtField, 'LD-4');
  await escrever(RegisterClubKeys.addressField, 'Rua das Flores, 100');
  await escrever(RegisterClubKeys.presidentNameField, 'Ana Souza');
  await escrever(RegisterClubKeys.presidentPhoneField, '69999990001');
  await escrever(RegisterClubKeys.secretaryNameField, 'Carlos Lima');
  await escrever(RegisterClubKeys.secretaryPhoneField, '69999990002');
  await tester.pumpAndSettle();
}

/// Dá tempo de a emissão do fluxo de autenticação chegar ao provider.
Future<void> _propagar() =>
    Future<void>.delayed(const Duration(milliseconds: 10));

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
      // Localiza pelo campo de usuário: o botão do Google, que servia de
      // marca da tela de entrada, deixou de existir.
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
      await tester.pumpAndSettle();

      // O redirecionamento reagiu — que é o que o `refreshListenable` faz…
      expect(_location(router), Routes.club);
      // …e é o **mesmo** roteador que reagiu.
      expect(identical(container.read(appRouterProvider), router), isTrue);
    });
  });

  group('o cadastro do clube sobrevive à sessão que ele mesmo abre', () {
    testWidgets(
      'a sessão aberta no meio do envio não desmonta o formulário, e a falha '
      'do cadastro aparece',
      (tester) async {
        final repositorio = _ClubRepositoryQueFalha();
        final auth = _FakeAuth();
        final container = _container(auth, clubRepository: repositorio);
        await _pumpApp(tester, container);

        final router = container.read(appRouterProvider);
        router.go(Routes.registerClub);
        await tester.pumpAndSettle();

        await _preencherCadastro(tester);
        await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
        await tester.tap(find.byKey(SubmitBarKeys.submit));
        await tester.pumpAndSettle();

        // A sessão foi mesmo aberta no meio: é a condição do bug.
        expect(container.read(isSignedInProvider), isTrue);
        // E o cadastro chegou a ser tentado.
        expect(repositorio.chamadas, 1);

        // O formulário continua onde estava — antes, o roteador recriado
        // levava para `/clube` e a tela sumia.
        expect(_location(router), Routes.registerClub);
        expect(find.byKey(RegisterClubKeys.nameField), findsOneWidget);

        // A falha é mostrada, em vez de engolida pelo `if (mounted)`.
        expect(find.text(const NetworkFailure().message), findsOneWidget);

        // E o que foi digitado continua lá.
        expect(find.text('Lions Clube de Teste'), findsOneWidget);
      },
    );
  });
}
