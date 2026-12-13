import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons;

import '../../helpers/feedback_finders.dart';
import '../../helpers/pump_app.dart';

/// Peças pequenas e compartilhadas: cabeçalho de seção, nota de rodapé,
/// faixa informativa, diálogo de confirmação e aviso curto de conclusão.
void main() {
  testWidgets('SectionHeader mostra o rótulo', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: SectionHeader('ATIVIDADES')),
      container: ProviderContainer(),
    );

    expect(find.text('ATIVIDADES'), findsOneWidget);
  });

  testWidgets('Footnote mostra o texto de apoio', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: Footnote('Regra explicada em uma frase.')),
      container: ProviderContainer(),
    );

    expect(find.text('Regra explicada em uma frase.'), findsOneWidget);
  });

  testWidgets('InfoBanner mostra o texto da faixa', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: InfoBanner('Ano encerrado')),
      container: ProviderContainer(),
    );

    expect(find.text('Ano encerrado'), findsOneWidget);
  });

  testWidgets('confirmAction devolve true ao confirmar', (tester) async {
    bool? resultado;

    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              resultado = await confirmAction(
                context,
                title: 'Cancelar atividade',
                message: 'Todo mundo perde os pontos dela.',
                confirmLabel: S.confirm,
                destructive: true,
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelar atividade'), findsOneWidget);
    expect(find.text('Todo mundo perde os pontos dela.'), findsOneWidget);

    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(resultado, isTrue);
  });

  testWidgets('confirmAction devolve false ao voltar', (tester) async {
    bool? resultado;

    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              resultado = await confirmAction(
                context,
                title: 'Encerrar ano',
                message: 'Isso apura o resultado final.',
                confirmLabel: S.confirm,
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.back));
    await tester.pumpAndSettle();

    expect(resultado, isFalse);
  });

  testWidgets('confirmAction fechado sem escolher também devolve false', (
    tester,
  ) async {
    // `showDialog` devolve `null` quando fechado por fora — o `?? false`
    // cobre justamente esse caminho, sem depender de nenhum botão.
    bool? resultado;

    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              resultado = await confirmAction(
                context,
                title: 'Bloquear clube',
                message: 'Ninguém consegue lançar.',
                confirmLabel: S.confirm,
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // Fecha por fora do diálogo — o barrier — sem tocar em nenhum botão.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(resultado, isFalse);
  });

  testWidgets('showDone mostra o aviso e substitui um anterior', (
    tester,
  ) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () => showDone(context, 'Presença salva.'),
            child: const Text('salvar'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('salvar'));
    await tester.pump();

    expect(find.text('Presença salva.'), findsOneWidget);

    // Um segundo aviso não empilha em cima do primeiro.
    await tester.tap(find.text('salvar'));
    await tester.pump();

    expect(find.text('Presença salva.'), findsOneWidget);
  });

  testWidgets('SectionHeader aparece na hora com reduzir movimento', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: SectionHeader('ATIVIDADES')),
      container: ProviderContainer(),
      reduceMotion: true,
    );
    await tester.pump();

    expect(find.text('ATIVIDADES'), findsOneWidget);
  });

  testWidgets('showDone mostra o aviso de sucesso com a mesma frase', (tester) async {
    await pumpButton(tester, (context) => showDone(context, 'Presença salva.'));

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(inToast(find.text('Presença salva.')), findsOneWidget);
    expect(inToast(find.byIcon(AppIcons.success.regular)), findsOneWidget);
  });

  testWidgets('showProblem mostra o aviso de erro com a mesma frase', (tester) async {
    await pumpButton(tester, (context) => showProblem(context, S.talkToBoardFailed));

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(inToast(find.text(S.talkToBoardFailed)), findsOneWidget);
    expect(inToast(find.byIcon(AppIcons.error.regular)), findsOneWidget);
    expect(inToast(find.byIcon(AppIcons.success.regular)), findsNothing);
  });

  testWidgets('confirmAction com onConfirm que dá certo fecha e devolve true', (tester) async {
    var calls = 0;
    bool? resultado;
    await pumpButton(tester, (context) async {
      resultado = await confirmAction(
        context,
        title: 'Encerrar ano',
        message: 'Isso apura o resultado final.',
        confirmLabel: S.confirm,
        onConfirm: () async => calls++,
      );
    });

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(resultado, isTrue);
    expect(confirmDialogFinder, findsNothing);
  });

  testWidgets('confirmAction com onConfirm que falha mostra o erro no diálogo e não fecha', (tester) async {
    var calls = 0;
    bool? resultado;
    await pumpButton(tester, (context) async {
      resultado = await confirmAction(
        context,
        title: 'Encerrar ano',
        message: 'Isso apura o resultado final.',
        confirmLabel: S.confirm,
        onConfirm: () async {
          calls++;
          throw Exception('x');
        },
      );
    });

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(confirmDialogFinder, findsOneWidget);
    expect(inConfirmDialog(find.text('Não foi possível concluir. Tente de novo.')), findsOneWidget);
    expect(resultado, isNull);
    expect(calls, 1);
  });

  testWidgets('confirmAction com holdLabel mostra o rótulo de segurar e só confirma segurando', (tester) async {
    bool? resultado;
    await pumpButton(tester, (context) async {
      resultado = await confirmAction(
        context,
        title: 'Apagar meu acesso?',
        message: 'Não dá para desfazer.',
        confirmLabel: 'Apagar',
        holdLabel: 'Segure para apagar',
        destructive: true,
      );
    });

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(inConfirmDialog(find.text('Segure para apagar')), findsOneWidget);
    expect(find.text('Apagar'), findsNothing);

    await tester.tap(inConfirmDialog(find.text('Segure para apagar')));
    await tester.pumpAndSettle();

    expect(confirmDialogFinder, findsOneWidget);
    expect(resultado, isNull);

    await holdToConfirm(tester, inConfirmDialog(find.text('Segure para apagar')));
    await tester.pumpAndSettle();

    expect(resultado, isTrue);
    expect(confirmDialogFinder, findsNothing);
  });
}

Future<void> pumpButton(WidgetTester tester, void Function(BuildContext context) onPressed) => pumpApp(
  tester,
  Builder(
    builder: (context) => Scaffold(
      body: ElevatedButton(onPressed: () => onPressed(context), child: const Text('abrir')),
    ),
  ),
  container: ProviderContainer(),
);
