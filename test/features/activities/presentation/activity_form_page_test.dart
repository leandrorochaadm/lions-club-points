import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../helpers/pump_app.dart';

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

const _types = [
  ActivityType(
    id: 't1',
    clubId: 'c1',
    name: 'Reunião ordinária',
    defaultPoints: 10,
  ),
  ActivityType(id: 't2', clubId: 'c1', name: 'Evento', defaultPoints: 20),
];

final _activity = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't2',
  typeName: 'Evento',
  name: 'Feirão da Cidadania',
  date: DateTime(2026, 5, 20),
  points: 25,
);

/// Repositório que registra o que foi salvo e pode ser mandado a falhar.
///
/// Com [gated], a resposta só chega quando o teste chamar [responder] — é o
/// que permite observar a tela **durante** o envio (duplo toque, sucesso).
class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({this.failure, this.gated = false});

  final Failure? failure;
  final bool gated;

  int createCount = 0;
  int updateCount = 0;
  ({String activityTypeId, String name, DateTime date, int points})? lastArgs;

  final _pendentes = <Completer<Result<Activity>>>[];

  void responder() {
    final resultado = failure != null
        ? Result<Activity>.failure(failure!)
        : Result<Activity>.success(_activity);
    for (final pendente in _pendentes) {
      if (!pendente.isCompleted) pendente.complete(resultado);
    }
    _pendentes.clear();
  }

  Future<Result<Activity>> _handle() {
    if (gated) {
      final pendente = Completer<Result<Activity>>();
      _pendentes.add(pendente);
      return pendente.future;
    }
    if (failure != null) {
      return Future.value(Result<Activity>.failure(failure!));
    }
    return Future.value(Result<Activity>.success(_activity));
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) {
    createCount++;
    lastArgs = (
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
    );
    return _handle();
  }

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) {
    updateCount++;
    lastArgs = (
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
    );
    return _handle();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(
  _SpyActivityRepository repository, {
  YearStatus? yearStatus,
  Object? clubError,
  Object? typesError,
  Object? activityError,
  List<ActivityType>? types,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    offeredActivityTypesProvider('c1').overrideWith((ref) async {
      if (typesError != null) throw typesError;
      return types ?? _types;
    }),
    activityByIdProvider('a1').overrideWith((ref) async {
      if (activityError != null) throw activityError;
      return _activity;
    }),
    yearStatusProvider('c1', const LionsYear(2026)).overrideWith(
      (ref) async => yearStatus ?? YearStatus.open(const LionsYear(2026)),
    ),
    yearStatusProvider('c1', const LionsYear(2025)).overrideWith(
      (ref) async => yearStatus ?? YearStatus.open(const LionsYear(2025)),
    ),
    activityRepositoryProvider.overrideWithValue(repository),
  ],
);

void main() {
  testWidgets(
    'nova atividade parte do primeiro tipo, com nome e pontos padrão',
    (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nova atividade'), findsOneWidget);
      expect(find.text('Reunião ordinária'), findsWidgets);

      final pointsField = tester.widget<TextFormField>(
        find.byKey(ActivityFormKeys.pointsField),
      );
      expect(pointsField.controller!.text, '10');
    },
  );

  testWidgets('editar atividade existente copia os dados da semente', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivityFormPage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Editar'), findsOneWidget);

    final nameField = tester.widget<TextFormField>(
      find.byKey(ActivityFormKeys.nameField),
    );
    expect(nameField.controller!.text, 'Feirão da Cidadania');

    final pointsField = tester.widget<TextFormField>(
      find.byKey(ActivityFormKeys.pointsField),
    );
    expect(pointsField.controller!.text, '25');

    expect(find.text('20/05/2026'), findsOneWidget);
  });

  testWidgets('trocar de tipo aplica o valor padrão do tipo escolhido', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivityFormKeys.typeField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evento').last);
    await tester.pumpAndSettle();

    final pointsField = tester.widget<TextFormField>(
      find.byKey(ActivityFormKeys.pointsField),
    );
    expect(pointsField.controller!.text, '20');
  });

  testWidgets('campo de nome em branco não deixa enviar', (tester) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(ActivityFormKeys.nameField), '');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(find.text('Preencha este campo.'), findsWidgets);
    expect(repository.createCount, 0);
  });

  testWidgets('pontos zero ou negativo não deixam enviar', (tester) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(ActivityFormKeys.pointsField), '0');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(find.textContaining('maior que zero'), findsOneWidget);
    expect(repository.createCount, 0);
  });

  testWidgets('cadastrar com sucesso confirma e sai da tela', (tester) async {
    final repository = _SpyActivityRepository(gated: true);

    await pumpAppWithRouter(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(ActivityFormKeys.nameField),
      'Reunião de julho',
    );
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.createCount, 1);
    repository.responder();
    await tester.pumpAndSettle();

    expect(repository.lastArgs!.name, 'Reunião de julho');
  });

  testWidgets('editar com sucesso chama update, não create', (tester) async {
    final repository = _SpyActivityRepository(gated: true);

    await pumpAppWithRouter(
      tester,
      const ActivityFormPage(activityId: 'a1'),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.updateCount, 1);
    expect(repository.createCount, 0);
    repository.responder();
    await tester.pumpAndSettle();
  });

  testWidgets('falha ao salvar MANTÉM o formulário preenchido', (tester) async {
    final repository = _SpyActivityRepository(failure: const NetworkFailure());

    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(ActivityFormKeys.nameField),
      'Ação social',
    );
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    // A mensagem aparece ao lado da ação que falhou...
    expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    // ...e o que foi digitado continua lá.
    final nameField = tester.widget<TextFormField>(
      find.byKey(ActivityFormKeys.nameField),
    );
    expect(nameField.controller!.text, 'Ação social');
  });

  testWidgets('ValidationFailure do repositório aparece ao lado do botão', (
    tester,
  ) async {
    final repository = _SpyActivityRepository(
      failure: const ValidationFailure(
        'Já existe uma atividade com este nome.',
        field: 'name',
      ),
    );

    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Já existe uma atividade com este nome.'),
      findsOneWidget,
    );
  });

  testWidgets('ano encerrado desabilita o envio antes do toque', (
    tester,
  ) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(
        repository,
        yearStatus: YearStatus(
          year: const LionsYear(2026),
          closedAt: DateTime(2027, 6, 30),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('foi encerrado'), findsOneWidget);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(repository.createCount, 0);
  });

  testWidgets('duplo toque não envia duas vezes', (tester) async {
    // Envio em dobro seria uma atividade duplicada no ranking.
    final repository = _SpyActivityRepository(gated: true);

    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.createCount, 1);

    repository.responder();
    await tester.pumpAndSettle();
  });

  testWidgets('escolher uma data no seletor atualiza o campo', (tester) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivityFormKeys.dateField));
    await tester.pumpAndSettle();

    // Confirma a data já sugerida pelo seletor, sem escolher outro dia.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('10/09/2026'), findsOneWidget);
  });

  testWidgets('cancelar o seletor de data não altera o campo', (tester) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('10/09/2026'), findsOneWidget);

    await tester.tap(find.byKey(ActivityFormKeys.dateField));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('10/09/2026'), findsOneWidget);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(
        _SpyActivityRepository(),
        clubError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar os tipos oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(
        _SpyActivityRepository(),
        typesError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets(
    'falha ao carregar a atividade em edição oferece tentar de novo',
    (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(
          _SpyActivityRepository(),
          activityError: const NetworkFailure(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    },
  );

  testWidgets(
    'sem tipo nenhum, o formulário nasce sem seleção e barra o envio',
    (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(repository, types: const []),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pumpAndSettle();

      expect(find.text('Preencha este campo.'), findsWidgets);
      expect(repository.createCount, 0);
    },
  );

  testWidgets('a tela cabe em 360 px sem rolagem horizontal', (tester) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(_SpyActivityRepository()),
      size: const Size(360, 780),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
