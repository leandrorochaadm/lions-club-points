import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:tekton_core/tekton_core.dart' show AppSheetHeader;

import '../../helpers/pump_app.dart';

/// A fronteira da área de transferência.
///
/// **É a peça que existe por causa de um defeito em uso.** No painel do
/// administrador, emitir um convite fazia diálogo → rede → copiar; o navegador
/// recusa a cópia depois de um `await` de rede (a *transient user activation*
/// já expirou), a `PlatformException` escapava, e ela levava junto tudo que
/// vinha depois — a mensagem de sucesso e o `ref.invalidate`. O convite existia
/// no banco e a tela não dizia nada.
///
/// Estes casos travam as duas metades: a exceção não escapa, e o texto não se
/// perde.
void main() {
  const texto = 'https://exemplo.test/convite/LIONS-ABC234';

  /// Encena a área de transferência.
  ///
  /// [falharAte] diz quantas tentativas recusam antes de a próxima passar —
  /// é assim que se distingue "o navegador recusou depois da rede" de "recusa
  /// sempre", que são desfechos diferentes na tela.
  ({int Function() tentativas, String? Function() copiado}) encena(
    WidgetTester tester, {
    int falharAte = 0,
  }) {
    var tentativas = 0;
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          tentativas++;
          if (tentativas <= falharAte) {
            throw PlatformException(code: 'copy_fail', message: 'Clipboard.setData failed.');
          }
          copiado = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return (tentativas: () => tentativas, copiado: () => copiado);
  }

  /// Uma tela mínima com um botão que chama o helper.
  ///
  /// O `Builder` importa: sem ele o `context` seria o de fora do `Scaffold`, e
  /// `ScaffoldMessenger.of` não acharia o messenger da mensagem de sucesso.
  /// Devolve um **getter**, e não o valor: a exceção, se houver, só aconteceria
  /// no toque — que é depois desta função retornar.
  Future<Object? Function()> montar(WidgetTester tester, {String conteudo = texto}) async {
    Object? escapou;
    await pumpApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              try {
                await copyToClipboard(context, conteudo, successMessage: S.inviteCopied);
              } on Object catch (e) {
                escapou = e;
              }
            },
            child: const Text('copiar'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );
    return () => escapou;
  }

  Future<void> tocarCopiar(WidgetTester tester) async {
    await tester.tap(find.text('copiar'));
    await tester.pumpAndSettle();
  }

  testWidgets('copiando, o texto vai e a confirmação aparece', (tester) async {
    final area = encena(tester);
    await montar(tester);

    await tocarCopiar(tester);

    expect(area.copiado(), texto);
    expect(find.text(S.inviteCopied), findsOneWidget);
    // Nada de diálogo quando deu certo — ele é o socorro, não o caminho.
    expect(find.byKey(CopyKeys.manualDialog), findsNothing);
  });

  testWidgets('recusado, o texto aparece num diálogo — e não se perde', (tester) async {
    // **O caso que motivou o helper.** Sem ele, o código do convite sumia: não
    // fica em lugar nenhum da tela depois de emitido.
    encena(tester, falharAte: 1);
    await montar(tester);

    await tocarCopiar(tester);

    expect(find.byKey(CopyKeys.manualDialog), findsOneWidget);
    expect(find.byKey(CopyKeys.manualText), findsOneWidget);
    expect(find.text(S.inviteCopied), findsNothing);
  });

  testWidgets('o texto do diálogo é selecionável, e é o texto inteiro', (tester) async {
    // **É a promessa que a mensagem faz** — "selecione o texto e copie à mão".
    // Um `Text` comum não se seleciona no Flutter Web, e a saída anunciada não
    // existiria: o convite ficaria à vista e fora de alcance.
    encena(tester, falharAte: 1);
    await montar(tester);

    await tocarCopiar(tester);

    final campo = tester.widget<SelectableText>(find.byKey(CopyKeys.manualText));
    expect(campo.data, texto);
  });

  testWidgets('selecionar de verdade funciona, e pega o link inteiro', (tester) async {
    // O caso acima prova o **tipo** do widget; este prova o **comportamento**.
    // São coisas diferentes: um `SelectableText` com `enableInteractiveSelection`
    // desligado passaria no primeiro e falharia aqui, e é este que a mensagem
    // "selecione o texto e copie à mão" promete.
    encena(tester, falharAte: 99);
    await montar(tester);
    await tocarCopiar(tester);

    // Toque longo seleciona a palavra; o gesto seguinte estende para tudo.
    await tester.longPress(find.byKey(CopyKeys.manualText));
    await tester.pumpAndSettle();

    final editavel = tester.widget<EditableText>(
      find.descendant(of: find.byKey(CopyKeys.manualText), matching: find.byType(EditableText)),
    );
    final selecao = editavel.controller.selection;

    expect(selecao.isCollapsed, isFalse, reason: 'o toque longo tem de selecionar algo');
    // E o conteúdo alcançável é o link inteiro — nada foi truncado na exibição.
    expect(editavel.controller.text, texto);
  });

  testWidgets('o botão do diálogo tenta de novo — e o toque é gesto fresco', (tester) async {
    // A segunda tentativa nasce de um toque, sem rede no meio: a janela de
    // ativação do navegador está aberta, e é por isso que costuma passar.
    final area = encena(tester, falharAte: 1);
    await montar(tester);
    await tocarCopiar(tester);

    await tester.tap(find.byKey(CopyKeys.manualCopy));
    await tester.pumpAndSettle();

    expect(area.copiado(), texto);
    expect(area.tentativas(), 2);
    // Deu certo: o diálogo sai e a confirmação entra.
    expect(find.byKey(CopyKeys.manualDialog), findsNothing);
    expect(find.text(S.inviteCopied), findsOneWidget);
  });

  testWidgets('recusando de novo, o diálogo fica de pé com o texto à vista', (tester) async {
    // Fechar aqui seria levar embora a última cópia do convite. O aviso muda,
    // o texto permanece.
    encena(tester, falharAte: 99);
    await montar(tester);
    await tocarCopiar(tester);

    await tester.tap(find.byKey(CopyKeys.manualCopy));
    await tester.pumpAndSettle();

    expect(find.text(S.copyStillBlocked), findsOneWidget);
    expect(find.byKey(CopyKeys.manualDialog), findsOneWidget);
    expect(find.byKey(CopyKeys.manualText), findsOneWidget);
    // E não empilha um segundo diálogo por cima do primeiro.
    expect(find.byType(AppSheetHeader), findsOneWidget);
  });

  testWidgets('fechar o diálogo é escolha de quem já copiou à mão', (tester) async {
    encena(tester, falharAte: 99);
    await montar(tester);
    await tocarCopiar(tester);

    await tester.tap(find.byKey(CopyKeys.manualClose));
    await tester.pumpAndSettle();

    expect(find.byKey(CopyKeys.manualDialog), findsNothing);
  });

  testWidgets('a recusa nunca escapa para quem chamou', (tester) async {
    // **É a metade que custou caro.** A exceção escapando derrubava o resto do
    // método — inclusive o `ref.invalidate` que atualizaria a lista —, e o
    // convite recém-criado no banco não aparecia em lugar nenhum.
    encena(tester, falharAte: 99);
    final escapou = await montar(tester);

    await tocarCopiar(tester);
    await tester.tap(find.byKey(CopyKeys.manualClose));
    await tester.pumpAndSettle();

    expect(escapou(), isNull);
  });
}
