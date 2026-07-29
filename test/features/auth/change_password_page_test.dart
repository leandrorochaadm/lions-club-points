import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/change_password_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/pump_app.dart';

/// Conta que acabou de entrar com a senha inicial — o WhatsApp da pessoa.
class _FakeAuth implements AuthRepository {
  _FakeAuth({this.googleLinked = false, this.mustChange = true});

  bool googleLinked;
  bool mustChange;

  String? changedTo;
  int linkGoogleCalls = 0;
  int finishGoogleCalls = 0;

  @override
  String? get currentLogin => '69999990002';

  @override
  bool get mustChangePassword => mustChange;

  @override
  bool get hasGoogleIdentity => googleLinked;

  @override
  Future<Result<void>> changeOwnPassword(String password) async {
    changedTo = password;
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> linkGoogle() async {
    linkGoogleCalls++;
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> finishGoogleSetup() async {
    finishGoogleCalls++;
    return const Result<void>.success(null);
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

void main() {
  testWidgets('oferece as duas formas de entrar daqui em diante', (
    tester,
  ) async {
    // O requisito prevê os dois caminhos, e a pessoa escolhe no primeiro
    // acesso: conta do Google, para quem já usa no celular, ou uma senha.
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(_FakeAuth()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Usar a minha conta Google'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nova senha'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Digite a senha de novo'),
      findsOneWidget,
    );
    expect(find.text('Salvar minha senha'), findsOneWidget);
  });

  testWidgets('não tem saída: sem voltar e sem fechar', (tester) async {
    // Deixar pular tornaria permanente uma senha que meio clube conhece.
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(_FakeAuth()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackButton), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.byType(PopScope), findsOneWidget);
    expect(
      tester.widget<PopScope<Object?>>(find.byType(PopScope)).canPop,
      isFalse,
    );
  });

  testWidgets('recusa a senha que é o próprio WhatsApp', (tester) async {
    // Sem isto, a troca obrigatória seria teatro: a pessoa "trocaria" pela
    // mesma senha que meio clube conhece.
    final auth = _FakeAuth();
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '69999990002');
    await tester.enterText(find.byType(TextFormField).last, '69999990002');
    await tester.tap(find.text('Salvar minha senha'));
    await tester.pumpAndSettle();

    expect(
      find.text('Escolha uma senha diferente do seu WhatsApp.'),
      findsOneWidget,
    );
    expect(auth.changedTo, isNull);
  });

  testWidgets('recusa quando as duas digitações não batem', (tester) async {
    final auth = _FakeAuth();
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'reuniao2026');
    await tester.enterText(find.byType(TextFormField).last, 'reuniao2025');
    await tester.tap(find.text('Salvar minha senha'));
    await tester.pumpAndSettle();

    expect(find.text('As duas senhas não são iguais.'), findsOneWidget);
    expect(auth.changedTo, isNull);
  });

  testWidgets('salva a senha nova quando ela serve', (tester) async {
    final auth = _FakeAuth();
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'reuniao2026');
    await tester.enterText(find.byType(TextFormField).last, 'reuniao2026');
    await tester.tap(find.text('Salvar minha senha'));
    await tester.pumpAndSettle();

    expect(auth.changedTo, 'reuniao2026');
  });

  testWidgets('escolher Google liga a conta', (tester) async {
    final auth = _FakeAuth();
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar a minha conta Google'));
    await tester.pumpAndSettle();

    expect(auth.linkGoogleCalls, 1);
  });

  testWidgets('ao voltar do Google, a senha inicial é aposentada', (
    tester,
  ) async {
    // Ligar o Google não invalida a senha antiga — e ela é o WhatsApp da
    // pessoa. Sem esta etapa, escolher Google seria a porta de fuga da regra.
    final auth = _FakeAuth(googleLinked: true);
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    expect(auth.finishGoogleCalls, 1);
  });

  testWidgets('quem já tem Google e já trocou a senha não é incomodado', (
    tester,
  ) async {
    final auth = _FakeAuth(googleLinked: true, mustChange: false);
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    expect(auth.finishGoogleCalls, 0);
  });
}
