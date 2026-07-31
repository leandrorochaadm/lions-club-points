import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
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

  /// Quantas vezes `changes` foi lida — sobe a cada rebuild de
  /// `authChangesProvider`, inclusive quando um `ref.invalidate` o força.
  int changesReads = 0;

  /// Controla quando `changeOwnPassword` responde — permite ver o envio
  /// atravessar um quadro em `AsyncLoading`, como o `SubmitBar` exige para
  /// reconhecer a transição para sucesso.
  Completer<Result<void>>? pendingChange;

  @override
  String? get currentLogin => '69999990002';

  @override
  bool get mustChangePassword => mustChange;

  @override
  bool get hasGoogleIdentity => googleLinked;

  @override
  Future<Result<void>> changeOwnPassword(String password) {
    changedTo = password;
    if (pendingChange != null) return pendingChange!.future;
    return Future.value(const Result<void>.success(null));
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
  Stream<AuthState> get changes {
    changesReads++;
    return const Stream<AuthState>.empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_FakeAuth auth) => ProviderContainer(
  overrides: [authRepositoryProvider.overrideWithValue(auth)],
);

void main() {
  testWidgets('oferece uma forma só: escolher a senha', (tester) async {
    // O caminho do Google saiu da interface, e saiu **junto** com o botão de
    // entrar da tela de entrada: `finishGoogleSetup` troca a senha por uma
    // aleatória de 40 caracteres, então ligar o Google aqui sem o botão de
    // entrar lá deixaria a conta sem porta nenhuma.
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(_FakeAuth()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ChangePasswordKeys.useGoogle), findsNothing);
    expect(find.text(S.useGoogleInstead), findsNothing);
    expect(find.text(S.or), findsNothing);
    expect(find.byKey(ChangePasswordKeys.password), findsOneWidget);
    expect(find.byKey(ChangePasswordKeys.confirmation), findsOneWidget);
    expect(find.byKey(SubmitBarKeys.submit), findsOneWidget);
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

    await tester.enterText(
      find.byKey(ChangePasswordKeys.password),
      '69999990002',
    );
    await tester.enterText(
      find.byKey(ChangePasswordKeys.confirmation),
      '69999990002',
    );
    await tester.tap(find.byKey(SubmitBarKeys.submit));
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

    await tester.enterText(
      find.byKey(ChangePasswordKeys.password),
      'reuniao2026',
    );
    await tester.enterText(
      find.byKey(ChangePasswordKeys.confirmation),
      'reuniao2025',
    );
    await tester.tap(find.byKey(SubmitBarKeys.submit));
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

    await tester.enterText(
      find.byKey(ChangePasswordKeys.password),
      'reuniao2026',
    );
    await tester.enterText(
      find.byKey(ChangePasswordKeys.confirmation),
      'reuniao2026',
    );
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(auth.changedTo, 'reuniao2026');
  });

  testWidgets('a tela não liga conta do Google por conta própria', (
    tester,
  ) async {
    // Sem o botão, não há nada que chame `linkGoogle` — e é preciso afirmar
    // isso, senão a remoção volta em silêncio no próximo refactor.
    final auth = _FakeAuth();
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(auth),
    );
    await tester.pumpAndSettle();

    expect(auth.linkGoogleCalls, 0);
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

  testWidgets(
    'sucesso ao trocar a senha reavisa o roteador, para ele reavaliar o acesso',
    (tester) async {
      // O roteador é quem decide sair desta tela — ela não navega sozinha.
      // Ele reage a `authChangesProvider`; sem o `invalidate` no sucesso, a
      // marcação de senha inicial continuaria valendo e o roteador não teria
      // motivo para reavaliar.
      final auth = _FakeAuth()..pendingChange = Completer<Result<void>>();
      final container = _container(auth);
      // Mantém o provider vivo: sem um ouvinte, `invalidate` não reconstrói
      // nada, e a chamada que queremos flagrar não aconteceria.
      container.listen(authChangesProvider, (_, _) {});

      await pumpApp(tester, const ChangePasswordPage(), container: container);
      await tester.pumpAndSettle();
      final leiturasAntes = auth.changesReads;

      await tester.enterText(
        find.byKey(ChangePasswordKeys.password),
        'reuniao2026',
      );
      await tester.enterText(
        find.byKey(ChangePasswordKeys.confirmation),
        'reuniao2026',
      );
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();

      auth.pendingChange!.complete(const Result<void>.success(null));
      await tester.pumpAndSettle();

      expect(auth.changesReads, greaterThan(leiturasAntes));
    },
  );
}
