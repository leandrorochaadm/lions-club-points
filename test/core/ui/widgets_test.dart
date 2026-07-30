import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/widgets.dart';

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
}
