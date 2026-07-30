import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/catalog_page.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

import '../../helpers/pump_app.dart';

/// `CatalogPage` serve às duas telas de manutenção de pontuação — tipos de
/// atividade e motivos de pontos avulsos — então um teste aqui vale para as
/// duas.
class _Catalogo {
  _Catalogo(this.items);

  List<CatalogItem> items;
  ({String? id, String name, int points})? salvo;
  String? arquivado;
  Result<void> Function({
    String? id,
    required String name,
    required int points,
  })?
  onSaveResult;
  Result<void> Function(String id)? onArchiveResult;

  Future<Result<void>> save({
    String? id,
    required String name,
    required int points,
  }) async {
    salvo = (id: id, name: name, points: points);
    return onSaveResult?.call(id: id, name: name, points: points) ??
        const Result<void>.success(null);
  }

  Future<Result<void>> archive(String id) async {
    arquivado = id;
    return onArchiveResult?.call(id) ?? const Result<void>.success(null);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Catalogo catalogo, {
  AsyncValue<List<CatalogItem>>? items,
}) => pumpApp(
  tester,
  CatalogPage(
    title: 'Tipos de atividade',
    footnote: 'Mudar o valor não altera o que já foi lançado.',
    items: items ?? AsyncData(catalogo.items),
    onRetry: () {},
    onSave: catalogo.save,
    onArchive: catalogo.archive,
  ),
  container: ProviderContainer(),
);

void main() {
  const item = CatalogItem(
    id: '1',
    name: 'Reunião',
    points: 10,
    isOffered: true,
  );
  const arquivadoItem = CatalogItem(
    id: '2',
    name: 'Campanha antiga',
    points: 5,
    isOffered: false,
  );

  testWidgets('lista vazia mostra o estado vazio com ação de cadastrar', (
    tester,
  ) async {
    final catalogo = _Catalogo([]);
    await _pump(tester, catalogo, items: const AsyncData([]));
    await tester.pumpAndSettle();

    expect(find.text('Nada cadastrado ainda'), findsOneWidget);

    // A ação do estado vazio também cria — mesmo caminho do botão '+'.
    await tester.tap(find.byKey(StateViewsKeys.emptyAction));
    await tester.pumpAndSettle();

    expect(find.text(S.add), findsWidgets);
    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Reunião');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '10');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(catalogo.salvo, (id: null, name: 'Reunião', points: 10));
  });

  testWidgets('adicionar pelo botão + cria um item novo', (tester) async {
    final catalogo = _Catalogo([item]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Campanha');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '20');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(catalogo.salvo, (id: null, name: 'Campanha', points: 20));
  });

  testWidgets('editar um item existente envia o id dele', (tester) async {
    final catalogo = _Catalogo([item]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(item.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.edit));
    await tester.pumpAndSettle();

    // O formulário chega semeado com o que já existe.
    expect(
      tester
          .widget<TextFormField>(find.byKey(CatalogPageKeys.dialogName))
          .controller
          ?.text,
      'Reunião',
    );

    await tester.enterText(
      find.byKey(CatalogPageKeys.dialogName),
      'Reunião mensal',
    );
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(catalogo.salvo?.id, item.id);
    expect(catalogo.salvo?.name, 'Reunião mensal');
  });

  testWidgets('desistir da edição não altera nada', (tester) async {
    final catalogo = _Catalogo([item]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.dialogBack));
    await tester.pumpAndSettle();

    expect(catalogo.salvo, isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('arquivar mostra a palavra, não só muda a cor', (tester) async {
    final catalogo = _Catalogo([item, arquivadoItem]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    expect(find.text('${arquivadoItem.name} (${S.archived})'), findsOneWidget);
    // Item ainda oferecido mostra a ação de arquivar; o já arquivado, não.
    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(arquivadoItem.id)));
    await tester.pumpAndSettle();
    expect(find.text(S.archive), findsNothing);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(item.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.archive));
    await tester.pumpAndSettle();

    expect(catalogo.arquivado, item.id);
  });

  testWidgets('falha ao salvar aparece na faixa de conclusão', (tester) async {
    final catalogo = _Catalogo([item])
      ..onSaveResult = ({id, required name, required points}) =>
          const Result<void>.failure(NetworkFailure());
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Nova');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '5');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('falha ao arquivar aparece na faixa de conclusão', (
    tester,
  ) async {
    final catalogo = _Catalogo([item])
      ..onArchiveResult = (id) => const Result<void>.failure(NetworkFailure());
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(item.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.archive));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('nome em branco não passa da validação', (tester) async {
    final catalogo = _Catalogo([item]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '5');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(S.requiredField), findsWidgets);
    expect(catalogo.salvo, isNull);
  });

  testWidgets('valor não positivo não passa da validação', (tester) async {
    final catalogo = _Catalogo([item]);
    await _pump(tester, catalogo);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Nova');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '0');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(S.pointsMustBePositive), findsOneWidget);
    expect(catalogo.salvo, isNull);
  });
}
