import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekton_core/tekton_core.dart' show AppAuthScaffold, AppButton, AppButtonVariant;

import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';

/// The login screen sits off `/`, so that signing in to [Routes.home] (REQ-001) is told apart from it.
const _loginPath = '/entrar-teste';

/// Tela de entrada — o primeiro contato de quem lança presença ou pontos.
class _FakeAuth implements AuthRepository {
  Completer<Result<void>>? pendingPassword;

  int senhaChamadas = 0;
  String? usuario;
  String? senha;

  @override
  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) {
    senhaChamadas++;
    usuario = username;
    senha = password;
    if (pendingPassword != null) return pendingPassword!.future;
    return Future.value(const Result<void>.success(null));
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_FakeAuth auth) => ProviderContainer(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
);

/// O texto que está no campo de WhatsApp, já com a máscara aplicada.
/// What each `finishAutofillContext` call asked for (`false` = do not save).
List<Object?> _autofillResets(WidgetTester tester) => tester.testTextInput.log
    .where((call) => call.method == 'TextInput.finishAutofillContext')
    .map((call) => call.arguments)
    .toList();

String _texto(WidgetTester tester) => tester
    .widget<TextField>(find.descendant(of: find.byKey(LoginKeys.username), matching: find.byType(TextField)))
    .controller!
    .text;

Finder _scroll() =>
    find.descendant(of: find.byType(AppAuthScaffold), matching: find.byType(SingleChildScrollView)).first;

void main() {
  testWidgets('mostra a entrada por senha, e nenhuma outra porta', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const LoginPage(),
      container: _container(_FakeAuth()),
    );
    await pumpAmbient(tester);

    expect(find.byKey(LoginKeys.username), findsOneWidget);
    expect(find.byKey(LoginKeys.password), findsOneWidget);
    expect(find.text(S.forgotPassword), findsOneWidget);

    // O convite chega pronto pelo WhatsApp, com o link. Não há botão para
    // quem já está com o link na mão — e quem não está não teria o que fazer
    // na tela de aceite.
    // The only buttons: sign in, create membership request and demo.
    expect(find.byType(AppButton), findsNWidgets(3));
    expect(find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(TextButton)), findsOneWidget);
  });

  testWidgets('a logo acompanha a altura da tela, dentro dos limites', (
    tester,
  ) async {
    Future<double> alturaDaLogo(Size tela) async {
      await pumpApp(
        tester,
        const LoginPage(),
        container: _container(_FakeAuth()),
        size: tela,
      );
      await pumpAmbient(tester);

      return tester.widget<SvgPicture>(find.byType(SvgPicture)).height!;
    }

    // Aparelho de referência do projeto (360x780).
    expect(await alturaDaLogo(const Size(360, 780)), closeTo(144, 1));

    // Tela baixa não faz a logo sumir...
    expect(await alturaDaLogo(const Size(360, 400)), 108);

    // ...e tela de computador não a deixa dominar o formulário.
    expect(await alturaDaLogo(const Size(1280, 1600)), 240);
  });

  testWidgets('o conteúdo fica centrado, e rola quando não cabe', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const LoginPage(),
      container: _container(_FakeAuth()),
    );
    await pumpAmbient(tester);

    // Centrado na vertical: a folga acima da logo é parecida com a folga
    // abaixo do último elemento. Colado no topo, a de cima seria ~0.
    final corpo = tester.getRect(_scroll());
    // The box the scaffold gives to the logo: the image has no width until decoded.
    final logo = tester.getRect(
      find.ancestor(of: find.byType(SvgPicture), matching: find.byType(AnimatedContainer)).first,
    );
    final rodape = tester.getRect(find.byKey(LoginKeys.version));

    final folgaAcima = logo.top - corpo.top;
    final folgaAbaixo = corpo.bottom - rodape.bottom;

    expect(folgaAcima, greaterThan(0));
    expect(folgaAcima, closeTo(folgaAbaixo, 8));

    // Centrado na horizontal: a logo fica no meio da largura disponível.
    expect(logo.center.dx, closeTo(corpo.center.dx, 1));
  });

  testWidgets('em tela baixa o conteúdo rola, sem estourar o layout', (
    tester,
  ) async {
    // Sem a rolagem, o campo de senha ficaria embaixo do teclado num celular
    // pequeno. Estouro de layout derruba este teste sozinho.
    await pumpApp(
      tester,
      const LoginPage(),
      container: _container(_FakeAuth()),
      size: const Size(360, 400),
    );
    await pumpAmbient(tester);

    final scroll = tester.widget<SingleChildScrollView>(_scroll());
    expect(scroll.physics, isNot(isA<NeverScrollableScrollPhysics>()));

    await tester.drag(_scroll(), const Offset(0, -80));
    await pumpAmbient(tester);

    expect(find.byKey(LoginKeys.password), findsOneWidget);
  });

  testWidgets('mostra a versão publicada', (tester) async {
    // Responde "o que está no ar?" sem abrir o GitHub — a pergunta que aparece
    // quando alguém do clube relata problema já corrigido.
    await pumpApp(
      tester,
      const LoginPage(),
      container: _container(_FakeAuth()),
    );
    await pumpAmbient(tester);

    // Aqui se confere que a tela **mostra** o rótulo; o formato dele tem teste
    // próprio, sem widget, em `test/core/version_label_test.dart`.
    expect(find.byKey(LoginKeys.version), findsOneWidget);
    expect(find.text(VersionLabel.text), findsOneWidget);

    // Copiável: o hash termina lido por WhatsApp quando alguém relata um
    // problema.
    final rotulo = tester.widget<SelectableText>(
      find.descendant(
        of: find.byKey(LoginKeys.version),
        matching: find.byType(SelectableText),
      ),
    );
    expect(rotulo.data, VersionLabel.text);
  });

  testWidgets('campos em branco não chegam a chamar o repositório', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await pumpAmbient(tester);

    expect(find.text(S.requiredField), findsWidgets);
    expect(auth.senhaChamadas, 0);
  });

  testWidgets('usuário e senha preenchidos entram com senha', (tester) async {
    final auth = _FakeAuth();
    // Com roteador: entrar dá certo, e o sucesso **sai da tela**. Sem ele o
    // `context.go` do `onSuccess` estoura.
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'reuniao2026');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await pumpAmbient(tester);

    expect(auth.senhaChamadas, 1);
    // O que sobe é o texto **mascarado**: quem normaliza é
    // `AuthRepository.emailFor`, que extrai os dígitos. A tela não desfaz a
    // própria máscara — seria a mesma regra em dois lugares.
    expect(auth.usuario, '(69) 99999-0001');
    expect(auth.senha, 'reuniao2026');
  });

  testWidgets('o campo nunca passa de onze dígitos, e o excedente fica à vista', (
    tester,
  ) async {
    // **É a falha que custou uma noite de investigação.** Sem máscara, este era
    // o único campo de WhatsApp do aplicativo que aceitava treze dígitos:
    // `5569999990001` virava outro endereço técnico, o Supabase respondia
    // `invalid_credentials`, e a tela dizia "Usuário ou senha incorretos" —
    // apontando para a senha, que estava certa.
    //
    // A máscara **não adivinha** que o `55` é código de país: ela trunca em
    // onze dígitos contados do começo. O ganho não é impedir o erro, é
    // torná-lo legível — `(55) 69999-9900` mostra um DDD que não existe, e
    // quem digitou vê. Sem máscara, os treze dígitos passavam sem sinal algum.
    final auth = _FakeAuth();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '+55 69 99999-0001');
    await pumpAmbient(tester);

    expect(find.text('(55) 69999-9900'), findsOneWidget);
    expect(Fmt.digits(_texto(tester)), hasLength(11));

    // E o caminho certo continua chegando ao endereço de sempre.
    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await pumpAmbient(tester);
    expect(AuthRepository.emailFor(_texto(tester)), '69999990001@clube.invalid');
  });

  testWidgets('o botão do campo revela e volta a esconder a senha', (
    tester,
  ) async {
    // A senha inicial é o WhatsApp da pessoa: número longo, digitado às cegas
    // erra fácil — daí o botão de ver.
    await pumpApp(
      tester,
      const LoginPage(),
      container: _container(_FakeAuth()),
    );
    await pumpAmbient(tester);

    TextField campoSenha() => tester.widget<TextField>(find.byType(TextField).last);

    expect(campoSenha().obscureText, isTrue);

    await tester.tap(find.byKey(LoginKeys.togglePassword));
    await pumpAmbient(tester);
    expect(campoSenha().obscureText, isFalse);

    await tester.tap(find.byKey(LoginKeys.togglePassword));
    await pumpAmbient(tester);
    expect(campoSenha().obscureText, isTrue);
    // No web, sem isso o Chrome trava o campo com a senha antiga.
    expect(_autofillResets(tester), [false, false]);
  });

  testWidgets('a única porta é usuário e senha', (tester) async {
    // Não há alternativa a oferecer, então não há o "ou" que separava duas.
    await pumpApp(tester, const LoginPage(), container: _container(_FakeAuth()));
    await pumpAmbient(tester);

    expect(find.text(S.or), findsNothing);
    expect(find.byKey(LoginKeys.username), findsOneWidget);
    expect(find.byKey(LoginKeys.password), findsOneWidget);
  });

  testWidgets('falha de rede aparece na faixa, sem perder o que foi digitado', (
    tester,
  ) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'reuniao2026');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(
      const Result<void>.failure(NetworkFailure()),
    );
    await pumpAmbient(tester);

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    // Mascarado, porque é o que ficou na tela — e continuar lá é o ponto do
    // teste: a faixa de erro não pode levar o que foi digitado.
    expect(find.text('(69) 99999-0001'), findsOneWidget);
    // Login que falhou limpa o preenchimento automático sem salvar a senha.
    expect(_autofillResets(tester), [false]);
  });

  testWidgets('teclado "concluído" na senha também tenta entrar', (
    tester,
  ) async {
    // O secretário digita e aperta "concluído" no teclado do celular — sem
    // isso, precisaria achar o botão lá embaixo com o teclado ocupando a tela.
    final auth = _FakeAuth();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.showKeyboard(find.byKey(LoginKeys.password));
    await tester.enterText(find.byKey(LoginKeys.password), 'reuniao2026');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await pumpAmbient(tester);

    expect(auth.senhaChamadas, 1);
  });

  testWidgets('sucesso ao entrar sai para o clube', (tester) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'reuniao2026');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(const Result<void>.success(null));
    await pumpAmbient(tester);

    expect(find.text('destino: ${Routes.home}'), findsOneWidget);
  });

  testWidgets('should show the create membership request button', (tester) async {
    await pumpApp(tester, const LoginPage(), container: _container(_FakeAuth()));
    await pumpAmbient(tester);

    final button = find.byKey(LoginKeys.membershipRequest);
    expect(button, findsOneWidget);
    expect(tester.widget(button), isA<AppButton>().having((b) => b.variant, 'variant', AppButtonVariant.outline));
    expect(find.descendant(of: button, matching: find.text('Criar cadastro')), findsOneWidget);
  });

  testWidgets('should open the membership request page when create is tapped', (tester) async {
    final auth = _FakeAuth();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      destinations: const [Routes.membershipRequest],
    );
    await pumpAmbient(tester);

    await tester.ensureVisible(find.byKey(LoginKeys.membershipRequest));
    await pumpAmbient(tester);
    await tester.tap(find.byKey(LoginKeys.membershipRequest));
    await pumpAmbient(tester);

    expect(find.text('destino: /criar-cadastro'), findsOneWidget);
    expect(auth.senhaChamadas, 0);
    // Pushed, not replaced: the sign in screen stays below, so the back arrow shows up.
    expect(GoRouter.of(tester.element(find.text('destino: /criar-cadastro'))).canPop(), isTrue);
  });

  // REQ-013: the board approves João's request: 1 new member in the club, João signs in and marks attendance
  // The new member and the account are proven in `supabase/test/rls_test.sql`; here, what João types on this screen
  // reaches that account. Marking attendance waits for the `attendance` module.
  testWidgets('should sign in to the approved account with the WhatsApp and password of the request', (tester) async {
    final auth = _FakeAuth();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '(69) 99999-0001');
    await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await pumpAmbient(tester);

    expect(auth.senhaChamadas, 1);
    expect(AuthRepository.emailFor(auth.usuario!), '69999990001@clube.invalid');
    expect(auth.senha, 'abcdefgh');
    expect(find.text('destino: ${Routes.home}'), findsOneWidget);
  });

  // REQ-004: João, WhatsApp (69) 99999-0001 and wrong password: 0 sign-ins, "WhatsApp ou senha não conferem" notice
  testWidgets('should show the REQ-004 notice and stay when WhatsApp or password do not match', (tester) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '(69) 99999-0001');
    await tester.enterText(find.byKey(LoginKeys.password), 'senhaerrada');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(const Result<void>.failure(AuthFailure()));
    await pumpAmbient(tester);

    expect(auth.senhaChamadas, 1);
    expect(
      find.descendant(
        of: find.byKey(SubmitBarKeys.errorBanner),
        matching: find.text('WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.'),
      ),
      findsOneWidget,
    );
    expect(find.text(const AuthFailure().message), findsNothing);
    expect(find.byKey(LoginKeys.username), findsOneWidget);
    expect(find.text('destino: ${Routes.home}'), findsNothing);
    expect(_autofillResets(tester), [false]);
  });

  // REQ-004: WhatsApp 99999-0001, without area code: 0 sign-ins, area code notice
  testWidgets('should ask for the area code and not sign in when the WhatsApp has no area code', (tester) async {
    final auth = _FakeAuth();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await pumpAmbient(tester);

    expect(
      find.descendant(of: find.byKey(LoginKeys.username), matching: find.text('Informe o seu WhatsApp com DDD.')),
      findsOneWidget,
    );
    expect(auth.senhaChamadas, 0);
  });

  // REQ-004: WhatsApp (69) 99999-0001 and empty password: 0 sign-ins, "Informe a sua senha." notice
  testWidgets('should ask for the password and not sign in when it is empty', (tester) async {
    final auth = _FakeAuth();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '(69) 99999-0001');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await pumpAmbient(tester);

    expect(
      find.descendant(of: find.byKey(LoginKeys.password), matching: find.text('Informe a sua senha.')),
      findsOneWidget,
    );
    expect(auth.senhaChamadas, 0);
  });

  testWidgets('should not show the REQ-004 notice on network failure', (tester) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpApp(tester, const LoginPage(), container: _container(auth));
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(const Result<void>.failure(NetworkFailure()));
    await pumpAmbient(tester);

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.text(S.signInRejected), findsNothing);
  });

  testWidgets('should sign in after a rejected attempt when the password is corrected', (tester) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'senhaerrada');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(const Result<void>.failure(AuthFailure()));
    await pumpAmbient(tester);

    expect(find.text(S.signInRejected), findsOneWidget);

    auth.pendingPassword = Completer<Result<void>>();
    await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    auth.pendingPassword!.complete(const Result<void>.success(null));
    await pumpAmbient(tester);

    expect(auth.senhaChamadas, 2);
    expect(auth.senha, 'abcdefgh');
    expect(find.text('destino: ${Routes.home}'), findsOneWidget);
  });

  testWidgets('should call sign in once when Entrar is tapped twice while sending', (tester) async {
    final auth = _FakeAuth()..pendingPassword = Completer<Result<void>>();
    await pumpAppWithRouter(
      tester,
      const LoginPage(),
      container: _container(auth),
      path: _loginPath,
      destinations: const [Routes.home],
    );
    await pumpAmbient(tester);

    await tester.enterText(find.byKey(LoginKeys.username), '69999990001');
    await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit), warnIfMissed: false);
    await tester.pump();

    expect(auth.senhaChamadas, 1);
    expect(
      tester
          .widget<TextButton>(
            find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(TextButton)),
          )
          .onPressed,
      isNull,
    );

    auth.pendingPassword!.complete(const Result<void>.success(null));
    await pumpAmbient(tester);
  });
}
