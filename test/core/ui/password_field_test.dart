import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/password_field.dart';

import '../../helpers/pump_app.dart';

/// O campo de senha e o botão que revela o que foi digitado.
///
/// A peça é de `core/` e vale para as três telas que pedem senha — entrar,
/// aceitar convite e trocar a senha no primeiro acesso. Por isso o teste mora
/// aqui: um teste por tela provaria que *aquela* tela ligou o campo certo; só
/// o teste da peça prova que a regra vale para a próxima tela também.
///
/// O que ele protege é caro em duas frentes:
///
/// - **o olho compartilhado** — revelar só um dos dois campos esconderia a
///   divergência entre senha e confirmação, e não há recuperação por e-mail
///   neste sistema: quem errar a confirmação fica trancado do lado de fora;
/// - **o descarte** — o notifier que vem de fora pertence a quem o passou.
///   Descartá-lo junto com o primeiro campo derrubaria o segundo, que ainda o
///   escuta, com "used after being disposed".
const _key = Key('campo-senha');
const _toggle = Key('campo-senha-olho');
const _confirmacao = Key('campo-confirmacao');

TextField _campo(WidgetTester tester, Key key) =>
    tester.widget<TextField>(find.descendant(of: find.byKey(key), matching: find.byType(TextField)));

void main() {
  testWidgets('nasce escondido', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PasswordField(
          key: _key,
          controller: TextEditingController(),
          labelText: S.password,
        ),
      ),
      container: ProviderContainer(),
    );

    expect(_campo(tester, _key).obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('o botão revela e esconde de novo', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PasswordField(
          key: _key,
          toggleKey: _toggle,
          controller: TextEditingController(),
          labelText: S.password,
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.byKey(_toggle));
    await tester.pump();
    expect(_campo(tester, _key).obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byKey(_toggle));
    await tester.pump();
    expect(_campo(tester, _key).obscureText, isTrue);
  });

  testWidgets('sem toggle não mostra botão nenhum', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: PasswordField(
          key: _key,
          controller: TextEditingController(),
          labelText: S.confirmPassword,
          showToggle: false,
        ),
      ),
      container: ProviderContainer(),
    );

    expect(find.byType(IconButton), findsNothing);
    expect(_campo(tester, _key).obscureText, isTrue);
  });

  testWidgets('o estado compartilhado revela os dois campos de uma vez', (tester) async {
    final reveal = ValueNotifier(true);
    addTearDown(reveal.dispose);

    await pumpApp(
      tester,
      Scaffold(
        body: Column(
          children: [
            PasswordField(
              key: _key,
              toggleKey: _toggle,
              controller: TextEditingController(),
              labelText: S.password,
              reveal: reveal,
            ),
            PasswordField(
              key: _confirmacao,
              controller: TextEditingController(),
              labelText: S.confirmPassword,
              reveal: reveal,
              showToggle: false,
            ),
          ],
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.byKey(_toggle));
    await tester.pump();

    expect(_campo(tester, _key).obscureText, isFalse);
    expect(_campo(tester, _confirmacao).obscureText, isFalse);
  });

  testWidgets('o notifier de fora sobrevive ao campo — quem passou é o dono', (tester) async {
    final reveal = ValueNotifier(true);
    addTearDown(reveal.dispose);

    await pumpApp(
      tester,
      Scaffold(
        body: PasswordField(
          controller: TextEditingController(),
          labelText: S.password,
          reveal: reveal,
        ),
      ),
      container: ProviderContainer(),
    );

    // Tira o campo de cena: se ele descartasse o notifier alheio, a linha
    // seguinte levantaria "A ValueNotifier was used after being disposed".
    await tester.pumpWidget(const SizedBox.shrink());
    expect(() => reveal.value = false, returnsNormally);
  });

  testWidgets('repassa rótulo, erro e validador ao campo', (tester) async {
    final formKey = GlobalKey<FormState>();

    await pumpApp(
      tester,
      Scaffold(
        body: Form(
          key: formKey,
          child: PasswordField(
            key: _key,
            controller: TextEditingController(),
            labelText: S.password,
            errorText: 'Senha em uso.',
            validator: (value) => (value ?? '').isEmpty ? S.requiredField : null,
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    expect(find.text(S.password), findsOneWidget);
    expect(find.text('Senha em uso.'), findsOneWidget);

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text(S.requiredField), findsOneWidget);
  });

  testWidgets('avisa quem digita e quem conclui no teclado', (tester) async {
    final digitado = <String>[];
    var concluiu = false;

    await pumpApp(
      tester,
      Scaffold(
        body: PasswordField(
          key: _key,
          controller: TextEditingController(),
          labelText: S.password,
          onChanged: digitado.add,
          onFieldSubmitted: (_) => concluiu = true,
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.enterText(find.byKey(_key), 'segredo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(digitado, ['segredo']);
    expect(concluiu, isTrue);
  });
}
