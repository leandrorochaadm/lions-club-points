import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppFab, AppListView, AppSwitchTile, StaggeredEntrance;

import '../../../helpers/pump_app.dart';

/// A tela de manutenção do catálogo único.
///
/// Absorveu o antigo `catalog_page_test.dart`, que cobria a `CatalogPage`
/// genérica — a tela servia a dois catálogos gêmeos, e o teste valia "para as
/// duas". Com um catálogo, os casos passaram para cá em vez de continuarem
/// testando uma abstração que não existe mais.
const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
);

const _reuniao = ActivityType(
  id: 't1',
  clubId: 'c1',
  name: 'Reunião ordinária',
  description: 'Reunião regular do clube.',
  defaultPoints: 10,
);

/// Tipo **sem descrição**: a linha não deve ganhar segunda linha em branco.
const _evento = ActivityType(
  id: 't2',
  clubId: 'c1',
  name: 'Evento',
  defaultPoints: 20,
);

/// Repositório que registra o que foi criado, alterado e arquivado.
class _SpyActivityTypeRepository implements ActivityTypeRepository {
  _SpyActivityTypeRepository({List<ActivityType>? types}) : types = types ?? const [_reuniao, _evento];

  List<ActivityType> types;
  ({String? id, String name, String? description, int points})? saved;
  String? archivedId;
  String? restoredId;
  Failure? createFailure;
  Failure? updateFailure;
  Failure? archiveFailure;
  Failure? restoreFailure;

  /// Quantas vezes a tela carregou o catálogo (`allActivityTypesProvider`).
  /// Sobe a cada `invalidate`, e é como o teste vê a lista recarregar.
  int typesLoads = 0;

  /// Quantas vezes a lista foi pedida **sem** filtro de oferecidos. O teto conta
  /// só os oferecidos, e para isso o usecase precisa da lista inteira.
  int listedAll = 0;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async {
    if (!onlyOffered) listedAll++;
    return Result.success(onlyOffered ? types.where((t) => t.isOffered).toList() : types);
  }

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    saved = (id: null, name: name, description: description, points: defaultPoints);
    if (createFailure case final failure?) return Result.failure(failure);
    return Result.success(
      ActivityType(
        id: 'novo',
        clubId: clubId,
        name: name,
        description: description,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    saved = (id: id, name: name, description: description, points: defaultPoints);
    if (updateFailure case final failure?) return Result.failure(failure);
    return Result.success(
      ActivityType(
        id: id,
        clubId: 'c1',
        name: name,
        description: description,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<void>> archive(String id) async {
    archivedId = id;
    if (archiveFailure case final failure?) return Result.failure(failure);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> restore(String id) async {
    restoredId = id;
    if (restoreFailure case final failure?) return Result.failure(failure);
    return const Result<void>.success(null);
  }
}

/// REQ-082: grava a marca Conta na sequência e, quando dá certo, troca a marca
/// no catálogo do repositório espião — como o banco faria —, para a lista
/// recarregada mostrar o tipo com a marca nova.
class _SpyStreakWriter implements ActivityTypeStreakWriter {
  _SpyStreakWriter(this.repository);

  final _SpyActivityTypeRepository repository;
  final calls = <({String id, bool value})>[];
  Failure? failure;

  /// Quando preenchido, a gravação só termina quando o teste completar: é como
  /// o teste toca de novo com a gravação ainda em andamento.
  Completer<void>? gate;

  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) async {
    calls.add((id: id, value: value));
    await gate?.future;
    if (failure case final failure?) return Result.failure(failure);
    repository.types = [
      for (final type in repository.types)
        if (type.id == id) type.copyWith(countsForStreak: value) else type,
    ];
    return const Result<void>.success(null);
  }
}

ProviderContainer _container(
  _SpyActivityTypeRepository repository, {
  _SpyStreakWriter? streakWriter,
  Object? clubError,
  Object? typesError,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    allActivityTypesProvider('c1').overrideWith((ref) async {
      repository.typesLoads++;
      if (typesError != null) throw typesError;
      return repository.types;
    }),
    activityTypeRepositoryProvider.overrideWithValue(repository),
    // O usecase real, com o gravador espião por baixo: nenhum teste de tela
    // alcança o banco.
    activityTypeStreakWriterProvider.overrideWithValue(streakWriter ?? _SpyStreakWriter(repository)),
    // O usecase real, com o repositório espião por baixo: é o teto que se quer
    // exercitar de ponta a ponta, e um usecase falso não teria teto nenhum.
    createActivityTypeProvider.overrideWithValue(CreateActivityType(repository)),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  _SpyActivityTypeRepository repository, {
  _SpyStreakWriter? streakWriter,
  Object? clubError,
  Object? typesError,
}) async {
  await pumpApp(
    tester,
    const ActivityTypesPage(),
    container: _container(
      repository,
      streakWriter: streakWriter,
      clubError: clubError,
      typesError: typesError,
    ),
  );
  await tester.pumpAndSettle();
}

/// Um tipo desativado — a lista o esconde até o interruptor ser tocado.
final _arquivado = ActivityType(
  id: 't3',
  clubId: 'c1',
  name: 'Visita a outro clube',
  description: 'Visita oficial a um clube vizinho, com registro em ata e assinatura do presidente anfitrião.',
  defaultPoints: 8,
  archivedAt: DateTime(2026),
);

/// Toca o chip "Mostrar desativados". Sem ele, os desativados não estão na
/// árvore — e o teste falha procurando o que a tela decidiu não mostrar.
Future<void> _revealArchived(WidgetTester tester) async {
  await tester.tap(find.byKey(ActivityTypesKeys.toggleArchived));
  await tester.pumpAndSettle();
}

/// Enche o catálogo até [offered] tipos oferecidos, mais [archived] arquivados.
List<ActivityType> _fill(int offered, {int archived = 0}) => [
  for (var i = 0; i < offered; i++) ActivityType(id: 'of$i', clubId: 'c1', name: 'Tipo $i', defaultPoints: 5),
  for (var i = 0; i < archived; i++)
    ActivityType(
      id: 'ar$i',
      clubId: 'c1',
      name: 'Arquivado $i',
      defaultPoints: 5,
      archivedAt: DateTime(2026),
    ),
];

/// The form field inside the `AppTextField` with [key].
Finder _fieldOf(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(TextFormField));

void main() {
  group('listagem', () {
    testWidgets('lista os tipos com o valor padrão', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      expect(find.byKey(ActivityTypesKeys.page), findsOneWidget);
      expect(find.text('Reunião ordinária'), findsOneWidget);
      expect(find.text('10 ${S.pointsShort}'), findsOneWidget);
    });

    testWidgets('mostra a descrição do tipo que tem uma', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      expect(find.text('Reunião regular do clube.'), findsOneWidget);
    });

    testWidgets('tipo sem descrição não ganha segunda linha', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: const [_evento]));

      // A linha existe; o subtítulo, não. Sem isto, um `Text('')` deixaria um
      // espaço vazio abaixo de cada nome.
      expect(find.text('Evento'), findsOneWidget);
      // Only the name and the points.
      expect(
        find.descendant(of: find.byKey(ActivityTypesKeys.row(_evento.id)), matching: find.byType(Text)),
        findsNWidgets(2),
      );
    });

    testWidgets('desativado aparece em palavra, não só em cor', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: [_reuniao, _arquivado]));
      await _revealArchived(tester);

      expect(find.text('Visita a outro clube (${S.archived})'), findsOneWidget);
    });

    testWidgets('desativado aparece atenuado, e o ativo não', (tester) async {
      // A cor é **reforço**: separa os dois estados de relance numa lista que os
      // mistura. Por isso o teste confere os dois lados — um nome apagado só
      // significa algo se o outro não estiver.
      await _pump(tester, _SpyActivityTypeRepository(types: [_reuniao, _arquivado]));
      await _revealArchived(tester);

      Color? corDoNome(String texto) => tester.widget<Text>(find.text(texto)).style?.color;

      final desativado = corDoNome('${_arquivado.name} (${S.archived})');
      final ativo = corDoNome(_reuniao.name);

      expect(desativado, isNot(ativo));
      // Atenuado, não outra cor: é o mesmo tom do tema, com opacidade — o que
      // mantém o contraste previsível no claro e no escuro.
      expect(desativado?.a, lessThan(ativo!.a));
    });

    testWidgets('o chip diz quantos estão escondidos', (tester) async {
      // O número no rótulo é o que responde "há algo escondido?" sem tocar.
      await _pump(tester, _SpyActivityTypeRepository(types: [_reuniao, _arquivado]));

      expect(find.text(S.showArchivedCount(1)), findsOneWidget);
    });

    testWidgets('sem nenhum desativado, o chip nem aparece', (tester) async {
      // Filtro que não filtra nada é ruído na tela de quem nunca desativou tipo.
      await _pump(tester, _SpyActivityTypeRepository());

      expect(find.byKey(ActivityTypesKeys.toggleArchived), findsNothing);
    });

    testWidgets('desativado fica escondido até o chip ser tocado', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: [_reuniao, _arquivado]));

      expect(find.byKey(ActivityTypesKeys.row(_arquivado.id)), findsNothing);
      expect(find.byKey(ActivityTypesKeys.row(_reuniao.id)), findsOneWidget);

      await _revealArchived(tester);
      expect(find.byKey(ActivityTypesKeys.row(_arquivado.id)), findsOneWidget);

      // E volta a esconder: o interruptor é de ida e volta.
      await _revealArchived(tester);
      expect(find.byKey(ActivityTypesKeys.row(_arquivado.id)), findsNothing);
    });

    testWidgets('só desativados não diz "nenhum tipo cadastrado"', (tester) async {
      // O clube tem tipo; o filtro é que os esconde. A dica precisa apontar o
      // interruptor, não mandar cadastrar outro.
      await _pump(tester, _SpyActivityTypeRepository(types: [_arquivado]));

      expect(find.text(S.catalogOnlyArchivedHint), findsOneWidget);
      expect(find.text(S.catalogEmptyHint), findsNothing);
    });

    testWidgets('catálogo vazio mostra o estado vazio com ação', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: const []));

      expect(find.text(S.catalogEmptyTitle), findsOneWidget);
      expect(find.text(S.catalogEmptyHint), findsOneWidget);
    });

    testWidgets('a nota de rodapé explica que o valor não reescreve o passado', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      expect(find.text(S.activityTypesFootnote), findsOneWidget);
    });
  });

  testWidgets('should list types with AppListView and one row per key', (tester) async {
    await _pump(tester, _SpyActivityTypeRepository(types: [_reuniao]));

    final row = find.byKey(ActivityTypesKeys.row(_reuniao.id));
    expect(find.byType(AppListView), findsOneWidget);
    expect(row, findsOneWidget);
    expect(find.ancestor(of: row, matching: find.byType(StaggeredEntrance)), findsOneWidget);
  });

  group('criar', () {
    // Rule 16: "Novo tipo de evento" is the floating button
    testWidgets('should add a type from the floating button', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      final fab = find.byKey(ActivityTypesKeys.addButton);
      expect(tester.widget(fab), isA<AppFab>());
      expect(find.descendant(of: fab, matching: find.text(S.newActivityType)), findsOneWidget);
      expect(S.newActivityType, 'Novo tipo de evento');

      await tester.tap(fab);
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityTypesKeys.dialogName), findsOneWidget);
    });

    testWidgets('should have no add button in the app bar', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      expect(find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton)), findsNothing);
      expect(find.descendant(of: find.byType(AppBar), matching: find.byKey(ActivityTypesKeys.addButton)), findsNothing);
    });

    testWidgets('cria com nome, descrição e pontos', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Campanha');
      await tester.enterText(
        find.byKey(ActivityTypesKeys.dialogDescription),
        'Ação em prol da comunidade.',
      );
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '15');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved, (
        id: null,
        name: 'Campanha',
        description: 'Ação em prol da comunidade.',
        points: 15,
      ));
    });

    testWidgets('descrição em branco chega como nula, não como string vazia', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Campanha');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '15');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      // String vazia viraria uma linha de descrição em branco na tabela pública
      // — e o `check` do banco a recusaria.
      expect(repository.saved?.description, isNull);
    });

    testWidgets('descrição só com espaços também chega como nula', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Campanha');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogDescription), '   ');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '15');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved?.description, isNull);
    });

    testWidgets('a ação do estado vazio cria pelo mesmo caminho do botão +', (tester) async {
      final repository = _SpyActivityTypeRepository(types: const []);
      await _pump(tester, repository);

      await tester.tap(find.byKey(StateViewsKeys.emptyAction));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Reunião');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '10');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved?.id, isNull);
      expect(repository.saved?.name, 'Reunião');
    });

    testWidgets('desistir do diálogo não salva nada', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.dialogBack));
      await tester.pumpAndSettle();

      expect(repository.saved, isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('nome em branco não passa da validação', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '5');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(S.requiredField), findsWidgets);
      expect(repository.saved, isNull);
    });

    testWidgets('valor não positivo não passa da validação', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Nova');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '0');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(S.pointsMustBePositive), findsOneWidget);
      expect(repository.saved, isNull);
    });

    testWidgets('valor não numérico não passa da validação', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Nova');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), 'dez');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(S.requiredField), findsWidgets);
      expect(repository.saved, isNull);
    });

    testWidgets('falha ao criar aparece na faixa de conclusão', (tester) async {
      final repository = _SpyActivityTypeRepository()..createFailure = const NetworkFailure();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Nova');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '5');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('nome repetido mostra a mensagem de duplicado', (tester) async {
      final repository = _SpyActivityTypeRepository()
        ..createFailure = const Duplicate('Já existe um tipo com este nome.', field: 'name');
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Evento');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '5');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text('Já existe um tipo com este nome.'), findsOneWidget);
    });
  });

  group('o teto de tipos oferecidos', () {
    testWidgets('com 19 oferecidos, o botão de adicionar está habilitado', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(19)));

      expect(
        tester.widget<AppFab>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
        isNotNull,
      );
      expect(find.byKey(ActivityTypesKeys.limitNotice), findsNothing);
    });

    testWidgets('should disable the floating button when the club has the maximum active types', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(20)));

      expect(
        tester.widget<AppFab>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
        isNull,
      );
    });

    testWidgets('com 20 oferecidos, o motivo aparece antes do toque', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(20)));

      // A mesma regra que o ano encerrado segue: descobrir o teto depois de
      // digitar nome, descrição e pontos é fazer o trabalho duas vezes.
      expect(find.byKey(ActivityTypesKeys.limitNotice), findsOneWidget);
      expect(find.text(S.activityTypeLimitReached), findsOneWidget);
    });

    testWidgets('o aviso do teto substitui a nota de rodapé, não se soma a ela', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(20)));

      // Duas notas empilhadas em 360 px empurram a última linha da lista para
      // fora da tela.
      expect(find.text(S.activityTypesFootnote), findsNothing);
    });

    testWidgets('arquivado não ocupa vaga: 19 oferecidos e 5 arquivados ainda cria', (tester) async {
      // **O invariante inteiro.** Contar a lista toda daria 24 e barraria um
      // clube que tem vaga — e o secretário ficaria sem saída sem entender por
      // quê.
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(19, archived: 5)));

      expect(
        tester.widget<AppFab>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
        isNotNull,
      );
      expect(find.byKey(ActivityTypesKeys.limitNotice), findsNothing);
    });

    testWidgets('o usecase recusa o 21º com a falha do teto', (tester) async {
      // O botão desabilitado é a primeira barreira; esta é a segunda, para o caso
      // de o 20º ter sido criado em outro lugar enquanto esta tela estava aberta.
      final repository = _SpyActivityTypeRepository(types: _fill(20));
      await pumpApp(
        tester,
        const ActivityTypesPage(),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            // A tela vê 19 e habilita o botão; o repositório tem 20.
            allActivityTypesProvider('c1').overrideWith((ref) async => _fill(19)),
            activityTypeRepositoryProvider.overrideWithValue(repository),
            createActivityTypeProvider.overrideWithValue(CreateActivityType(repository)),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ActivityTypesKeys.addButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'O vigésimo primeiro');
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '5');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(const ActivityTypeLimitReached().message), findsOneWidget);
      expect(repository.saved, isNull);
      expect(repository.listedAll, greaterThan(0));
    });
  });

  group('editar e arquivar', () {
    testWidgets('editar semeia o diálogo e envia o id', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.edit));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextFormField>(_fieldOf(ActivityTypesKeys.dialogName)).controller?.text,
        'Reunião ordinária',
      );
      expect(
        tester.widget<TextFormField>(_fieldOf(ActivityTypesKeys.dialogDescription)).controller?.text,
        'Reunião regular do clube.',
      );

      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Reunião mensal');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved?.id, _reuniao.id);
      expect(repository.saved?.name, 'Reunião mensal');
    });

    testWidgets('editar com o catálogo cheio continua permitido', (tester) async {
      // Renomear não consome vaga. Um teto que barrasse isto deixaria o catálogo
      // cheio congelado, sem conserto de digitação possível.
      final types = _fill(20);
      final repository = _SpyActivityTypeRepository(types: types);
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(types.first.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.edit));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Renomeado');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved?.name, 'Renomeado');
    });

    testWidgets('apagar a descrição na edição a envia como nula', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.edit));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ActivityTypesKeys.dialogDescription), '');
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(repository.saved?.description, isNull);
    });

    testWidgets('arquivar envia o id', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.archive));
      await tester.pumpAndSettle();

      expect(repository.archivedId, _reuniao.id);
    });

    testWidgets('tipo desativado troca "desativar" por "ativar" no menu', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: [_arquivado]));
      await _revealArchived(tester);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)));
      await tester.pumpAndSettle();

      // As duas ações são opostas: uma aparece, a outra não.
      expect(find.byKey(ActivityTypesKeys.menuArchive), findsNothing);
      expect(find.byKey(ActivityTypesKeys.menuRestore), findsOneWidget);
      expect(find.text(S.edit), findsOneWidget);
    });

    testWidgets('tipo ativo não oferece a ação de ativar', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityTypesKeys.menuArchive), findsOneWidget);
      expect(find.byKey(ActivityTypesKeys.menuRestore), findsNothing);
    });

    testWidgets('ativar envia o id', (tester) async {
      final repository = _SpyActivityTypeRepository(types: [_arquivado]);
      await _pump(tester, repository);
      await _revealArchived(tester);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.menuRestore));
      await tester.pumpAndSettle();

      expect(repository.restoredId, _arquivado.id);
    });

    testWidgets('ativar com o teto cheio é recusado antes de ir ao repositório', (tester) async {
      // Ativar consome vaga — é a decisão que o usecase existe para tomar. Sem
      // ela, o 21º tipo só seria barrado pelo gatilho do banco.
      final repository = _SpyActivityTypeRepository(types: [..._fill(20), _arquivado]);
      await _pump(tester, repository);
      await _revealArchived(tester);

      // Com 20 tipos acima dele, o desativado está fora da tela: sem rolar até
      // lá, o teste falharia por não achar o menu — e não pela regra.
      await tester.scrollUntilVisible(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)), 200);
      await tester.ensureVisible(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.menuRestore));
      await tester.pumpAndSettle();

      expect(repository.restoredId, isNull);
      expect(find.text(const ActivityTypeLimitReached().message), findsOneWidget);
    });

    testWidgets('falha ao ativar aparece na faixa de conclusão', (tester) async {
      final repository = _SpyActivityTypeRepository(types: [_arquivado])..restoreFailure = const PermissionDenied();
      await _pump(tester, repository);
      await _revealArchived(tester);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_arquivado.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.menuRestore));
      await tester.pumpAndSettle();

      expect(find.text(const PermissionDenied().message), findsOneWidget);
    });

    testWidgets('falha ao arquivar aparece na faixa de conclusão', (tester) async {
      final repository = _SpyActivityTypeRepository()..archiveFailure = const PermissionDenied();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.archive));
      await tester.pumpAndSettle();

      expect(find.text(const PermissionDenied().message), findsOneWidget);
    });

    testWidgets('falha ao editar aparece na faixa de conclusão', (tester) async {
      final repository = _SpyActivityTypeRepository()..updateFailure = const NetworkFailure();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.edit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('falhas de carregamento', () {
    testWidgets('falha ao carregar o clube oferece tentar de novo', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(), clubError: const NetworkFailure());

      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha ao carregar os tipos oferece tentar de novo', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(), typesError: const NetworkFailure());

      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  });

  group('a descrição cabe na linha', () {
    /// Exatamente 128 caracteres — o teto que o formulário permite
    /// (`maxLength: 128`). Completado por código, e não contado na mão: com o
    /// texto escrito à mão, uma vírgula a mais deixaria o teste medindo 127.
    // Completa com letras, não com espaço: espaço à direita não ocupa linha na
    // quebra de texto, e o teste mediria menos do que mostra.
    final cheia = 'Visita oficial a um clube vizinho, com registro em ata e assinatura do presidente '.padRight(
      128,
      'x',
    );

    testWidgets('128 caracteres aparecem inteiros em uma tela de 360 px', (tester) async {
      // **É a largura de referência do projeto.** O corte não aparece em tela de
      // teste padrão (800 px), e passaria despercebido até o celular do
      // secretário — que é onde a tela vive.
      tester.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      expect(cheia.length, 128);

      await _pump(
        tester,
        _SpyActivityTypeRepository(
          types: [ActivityType(id: 't9', clubId: 'c1', name: 'Visita', description: cheia, defaultPoints: 8)],
        ),
      );

      final paragrafo = tester.renderObject<RenderParagraph>(find.text(cheia));

      // Duas perguntas, e as duas precisam de resposta. A primeira: o texto
      // coube nas linhas permitidas — é o que reprova um `maxLines` baixo demais.
      expect(paragrafo.didExceedMaxLines, isFalse);

      // A segunda: a altura pintada é a de que o texto inteiro precisa, na
      // largura que sobrou para ele. Sozinha, a primeira passaria também se o
      // parágrafo tivesse sido espremido — é a medição que fecha a brecha.
      final medida = TextPainter(
        text: TextSpan(text: cheia, style: paragrafo.text.style),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: paragrafo.size.width);
      expect(paragrafo.size.height, medida.height);
    });
  });

  group('ficha do tipo', () {
    testWidgets('toque na linha abre a ficha com a descrição inteira', (tester) async {
      // Na lista a descrição é cortada; na ficha, não — é o motivo de ela
      // existir, e o único jeito de afirmar isso é comparar o `maxLines`.
      await _pump(tester, _SpyActivityTypeRepository(types: [_arquivado]));
      await _revealArchived(tester);

      await tester.tap(find.byKey(ActivityTypesKeys.row(_arquivado.id)));
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityTypesKeys.detailsSheet), findsOneWidget);
      final texto = tester.widget<Text>(find.byKey(ActivityTypesKeys.detailsDescription));
      expect(texto.data, _arquivado.description);
      expect(texto.maxLines, isNull);
    });

    testWidgets('a ficha diz a situação e o valor padrão', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      await tester.tap(find.byKey(ActivityTypesKeys.row(_reuniao.id)));
      await tester.pumpAndSettle();

      expect(find.text(S.typeStatusActive), findsOneWidget);
      expect(find.text(S.pointsLabel(_reuniao.defaultPoints)), findsOneWidget);
    });

    testWidgets('tipo sem descrição diz que não tem, em vez de espaço vazio', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: const [_evento]));

      await tester.tap(find.byKey(ActivityTypesKeys.row(_evento.id)));
      await tester.pumpAndSettle();

      expect(find.text(S.noDescription), findsOneWidget);
    });

    testWidgets('o botão da ficha desativa o tipo ativo', (tester) async {
      final repository = _SpyActivityTypeRepository();
      await _pump(tester, repository);

      await tester.tap(find.byKey(ActivityTypesKeys.row(_reuniao.id)));
      await tester.pumpAndSettle();
      expect(find.text(S.archive), findsOneWidget);

      await tester.tap(find.byKey(ActivityTypesKeys.detailsToggle));
      await tester.pumpAndSettle();

      expect(repository.archivedId, _reuniao.id);
      // A folha some antes de agir: a lista recarrega atrás dela.
      expect(find.byKey(ActivityTypesKeys.detailsSheet), findsNothing);
    });

    testWidgets('o botão da ficha ativa o tipo desativado', (tester) async {
      final repository = _SpyActivityTypeRepository(types: [_arquivado]);
      await _pump(tester, repository);
      await _revealArchived(tester);

      await tester.tap(find.byKey(ActivityTypesKeys.row(_arquivado.id)));
      await tester.pumpAndSettle();
      expect(find.text(S.restore), findsOneWidget);

      await tester.tap(find.byKey(ActivityTypesKeys.detailsToggle));
      await tester.pumpAndSettle();

      expect(repository.restoredId, _arquivado.id);
    });

    testWidgets('o botão editar da ficha abre o diálogo já preenchido', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository());

      await tester.tap(find.byKey(ActivityTypesKeys.row(_reuniao.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivityTypesKeys.detailsEdit));
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityTypesKeys.dialogSave), findsOneWidget);
      // Pelo campo, não pelo texto na tela: o nome também está na linha atrás do
      // diálogo, e `find.text` acharia os dois.
      final campo = tester.widget<TextFormField>(_fieldOf(ActivityTypesKeys.dialogName));
      expect(campo.controller?.text, _reuniao.name);
    });
  });

  group('conta na sequência', () {
    /// "Reunião ordinária" já com a marca, como todo Clube nasce (passo 05).
    const reuniaoMarcada = ActivityType(
      id: 't1',
      clubId: 'c1',
      name: 'Reunião ordinária',
      description: 'Reunião regular do clube.',
      defaultPoints: 10,
      countsForStreak: true,
    );
    const campanha = ActivityType(id: 't4', clubId: 'c1', name: 'Campanha', defaultPoints: 15);

    /// Conta as vibrações pedidas ao aparelho e guarda o tipo de cada uma.
    List<String> recordHaptics(WidgetTester tester) {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      return haptics;
    }

    Future<void> openDetails(WidgetTester tester, ActivityType type) async {
      await tester.tap(find.byKey(ActivityTypesKeys.row(type.id)));
      await tester.pumpAndSettle();
    }

    bool switchValue(WidgetTester tester, ActivityType type) =>
        tester.widget<AppSwitchTile>(find.byKey(ActivityTypesKeys.countsForStreakSwitch(type.id))).value;

    // REQ-082: the board taps the switch of "Campanha": 1 light vibration, 1 more type with the flag
    testWidgets('tocar no interruptor de "Campanha" vibra 1 vez e marca mais 1 tipo', (tester) async {
      final repository = _SpyActivityTypeRepository(types: const [reuniaoMarcada, _evento, campanha]);
      final writer = _SpyStreakWriter(repository);
      await _pump(tester, repository, streakWriter: writer);
      expect(repository.types.where((t) => t.countsForStreak), hasLength(1));

      await openDetails(tester, campanha);
      final haptics = recordHaptics(tester);
      final loadsBefore = repository.typesLoads;

      await tester.tap(find.byKey(ActivityTypesKeys.countsForStreakSwitch(campanha.id)));
      await tester.pumpAndSettle();

      expect(haptics, hasLength(1));
      // Leve: o clique de seleção ou o impacto leve, nunca o médio ou o pesado.
      expect(haptics.single, anyOf('HapticFeedbackType.selectionClick', 'HapticFeedbackType.lightImpact'));
      expect(writer.calls, [(id: campanha.id, value: true)]);
      expect(repository.types.where((t) => t.countsForStreak), hasLength(2));
      // A lista recarrega para mostrar a marca nova na linha.
      expect(repository.typesLoads, greaterThan(loadsBefore));
    });

    testWidgets('a ficha mostra o interruptor com o texto e a marca atual do tipo', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]));

      await openDetails(tester, reuniaoMarcada);
      final tile = tester.widget<AppSwitchTile>(find.byKey(ActivityTypesKeys.countsForStreakSwitch(reuniaoMarcada.id)));
      expect(tile.title, S.countsForStreak);
      expect(tile.title, 'Conta na sequência');
      expect(tile.subtitle, S.countsForStreakHint);
      expect(tile.value, isTrue);

      Navigator.of(tester.element(find.byKey(ActivityTypesKeys.detailsSheet))).pop();
      await tester.pumpAndSettle();
      await openDetails(tester, campanha);
      expect(switchValue(tester, campanha), isFalse);
    });

    testWidgets('depois de gravar, o interruptor muda na ficha aberta', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]));
      await openDetails(tester, campanha);

      await tester.tap(find.byKey(ActivityTypesKeys.countsForStreakSwitch(campanha.id)));
      await tester.pumpAndSettle();

      // A folha continua aberta: o interruptor não fecha a ficha.
      expect(find.byKey(ActivityTypesKeys.detailsSheet), findsOneWidget);
      expect(switchValue(tester, campanha), isTrue);
    });

    testWidgets('desmarcar "Reunião ordinária" grava false', (tester) async {
      final repository = _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]);
      final writer = _SpyStreakWriter(repository);
      await _pump(tester, repository, streakWriter: writer);
      await openDetails(tester, reuniaoMarcada);

      await tester.tap(find.byKey(ActivityTypesKeys.countsForStreakSwitch(reuniaoMarcada.id)));
      await tester.pumpAndSettle();

      expect(writer.calls, [(id: reuniaoMarcada.id, value: false)]);
      expect(switchValue(tester, reuniaoMarcada), isFalse);
    });

    testWidgets('falha ao gravar aparece na própria ficha e o interruptor volta', (tester) async {
      final repository = _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]);
      final writer = _SpyStreakWriter(repository)..failure = const NetworkFailure();
      await _pump(tester, repository, streakWriter: writer);
      await openDetails(tester, campanha);

      await tester.tap(find.byKey(ActivityTypesKeys.countsForStreakSwitch(campanha.id)));
      await tester.pumpAndSettle();

      // Dentro da folha: um aviso na faixa de baixo ficaria atrás dela.
      expect(
        find.descendant(
          of: find.byKey(ActivityTypesKeys.detailsSheet),
          matching: find.text(const NetworkFailure().message),
        ),
        findsOneWidget,
      );
      expect(switchValue(tester, campanha), isFalse);
      expect(repository.types.where((t) => t.countsForStreak), hasLength(1));
    });

    testWidgets('toque duplo com a gravação em andamento grava uma vez só', (tester) async {
      final repository = _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]);
      final writer = _SpyStreakWriter(repository)..gate = Completer<void>();
      await _pump(tester, repository, streakWriter: writer);
      await openDetails(tester, campanha);

      final key = ActivityTypesKeys.countsForStreakSwitch(campanha.id);
      await tester.tap(find.byKey(key));
      await tester.pump();
      // Travado enquanto grava.
      expect(tester.widget<AppSwitchTile>(find.byKey(key)).onChanged, isNull);
      await tester.tap(find.byKey(key), warnIfMissed: false);
      await tester.pump();

      writer.gate!.complete();
      await tester.pumpAndSettle();

      expect(writer.calls, [(id: campanha.id, value: true)]);
      expect(tester.widget<AppSwitchTile>(find.byKey(key)).onChanged, isNotNull);
    });

    testWidgets('a linha do tipo marcado mostra o sinal, com rótulo de leitura', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _SpyActivityTypeRepository(types: const [reuniaoMarcada, campanha]));

      expect(find.byKey(ActivityTypesKeys.countsForStreakMark(reuniaoMarcada.id)), findsOneWidget);
      expect(find.byKey(ActivityTypesKeys.countsForStreakMark(campanha.id)), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ActivityTypesKeys.row(reuniaoMarcada.id)),
          matching: find.bySemanticsLabel(RegExp(S.countsForStreak)),
        ),
        findsWidgets,
      );
      semantics.dispose();
    });
  });
}
