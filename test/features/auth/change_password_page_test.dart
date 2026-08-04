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
  /// A tela só é montada para quem ainda está com a senha inicial.
  bool mustChange = true;

  String? changedTo;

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
  Future<Result<void>> changeOwnPassword(String password) {
    changedTo = password;
    if (pendingChange != null) return pendingChange!.future;
    return Future.value(const Result<void>.success(null));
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
    // Escolher a senha é o único caminho: não há alternativa a oferecer nem
    // um "ou" a separar duas opções.
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(_FakeAuth()),
    );
    await tester.pumpAndSettle();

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

  testWidgets('o botão revela as duas senhas ao mesmo tempo', (tester) async {
    // A tela não tem saída e não há recuperação por e-mail: errar a
    // confirmação às cegas trancaria a pessoa do lado de fora. Revelar só um
    // dos campos esconderia justamente a divergência entre eles.
    await pumpApp(
      tester,
      const ChangePasswordPage(),
      container: _container(_FakeAuth()),
    );
    await tester.pumpAndSettle();

    List<bool> escondidas() => tester.widgetList<TextField>(find.byType(TextField)).map((c) => c.obscureText).toList();

    expect(escondidas(), [true, true]);

    await tester.tap(find.byKey(ChangePasswordKeys.togglePassword));
    await tester.pump();

    expect(escondidas(), [false, false]);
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
