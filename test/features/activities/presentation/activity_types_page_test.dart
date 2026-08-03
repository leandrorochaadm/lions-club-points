import 'package:flutter/material.dart';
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
  slug: 'lions-ji-parana-7k2m',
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
  Failure? createFailure;
  Failure? updateFailure;
  Failure? archiveFailure;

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
}

ProviderContainer _container(
  _SpyActivityTypeRepository repository, {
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
      if (typesError != null) throw typesError;
      return repository.types;
    }),
    activityTypeRepositoryProvider.overrideWithValue(repository),
    // O usecase real, com o repositório espião por baixo: é o teto que se quer
    // exercitar de ponta a ponta, e um usecase falso não teria teto nenhum.
    createActivityTypeProvider.overrideWithValue(CreateActivityType(repository)),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  _SpyActivityTypeRepository repository, {
  Object? clubError,
  Object? typesError,
}) async {
  await pumpApp(
    tester,
    const ActivityTypesPage(),
    container: _container(repository, clubError: clubError, typesError: typesError),
  );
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
      expect(tester.widget<ListTile>(find.byType(ListTile)).subtitle, isNull);
    });

    testWidgets('arquivado aparece em palavra, não só em cor', (tester) async {
      await _pump(
        tester,
        _SpyActivityTypeRepository(
          types: [
            _reuniao,
            ActivityType(
              id: 't3',
              clubId: 'c1',
              name: 'Visita a outro clube',
              defaultPoints: 8,
              archivedAt: DateTime(2026),
            ),
          ],
        ),
      );

      expect(find.text('Visita a outro clube (${S.archived})'), findsOneWidget);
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

  group('criar', () {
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
        tester.widget<IconButton>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
        isNotNull,
      );
      expect(find.byKey(ActivityTypesKeys.limitNotice), findsNothing);
    });

    testWidgets('com 20 oferecidos, o botão fica desabilitado', (tester) async {
      await _pump(tester, _SpyActivityTypeRepository(types: _fill(20)));

      expect(
        tester.widget<IconButton>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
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
        tester.widget<IconButton>(find.byKey(ActivityTypesKeys.addButton)).onPressed,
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
        tester.widget<TextFormField>(find.byKey(ActivityTypesKeys.dialogName)).controller?.text,
        'Reunião ordinária',
      );
      expect(
        tester.widget<TextFormField>(find.byKey(ActivityTypesKeys.dialogDescription)).controller?.text,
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

    testWidgets('tipo já arquivado não oferece a ação de arquivar', (tester) async {
      final arquivado = ActivityType(
        id: 't3',
        clubId: 'c1',
        name: 'Visita a outro clube',
        defaultPoints: 8,
        archivedAt: DateTime(2026),
      );
      await _pump(tester, _SpyActivityTypeRepository(types: [arquivado]));

      await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(arquivado.id)));
      await tester.pumpAndSettle();

      expect(find.text(S.archive), findsNothing);
      expect(find.text(S.edit), findsOneWidget);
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
}
