import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';

/// A composição do formulário único: gravar a participação **e** os participantes
/// num envio só.
///
/// É o que o usecase acrescenta. Sem ele, esta costura cairia no notifier — que é
/// `presentation`, e onde o guia de convenções a proíbe.
class _FakeRepository implements ActivityRepository {
  _FakeRepository({this.createFailure, this.updateFailure, this.attendanceFailure});

  Failure? createFailure;
  Failure? updateFailure;
  Failure? attendanceFailure;

  ({String clubId, String typeId, String name, DateTime date, int points, String? note, String? causeId})? created;
  ({String id, String typeId, String name, DateTime date, int points, String? note, String? causeId})? updated;
  ({String clubId, String activityId, Set<String> members})? attendance;

  /// Ordem das chamadas: a presença referencia a participação, e o id dela só
  /// existe depois da primeira gravação.
  final List<String> calls = [];

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    calls.add('create');
    created = (
      clubId: clubId,
      typeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      causeId: globalCauseId,
    );
    if (createFailure case final failure?) return Result.failure(failure);
    return Result.success(
      Activity(
        id: 'criada',
        clubId: clubId,
        activityTypeId: activityTypeId,
        typeName: 'Tipo',
        name: name,
        date: date,
        points: points,
        note: note,
        globalCauseId: globalCauseId,
      ),
    );
  }

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    calls.add('update');
    updated = (
      id: id,
      typeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      causeId: globalCauseId,
    );
    if (updateFailure case final failure?) return Result.failure(failure);
    return Result.success(
      Activity(
        id: id,
        clubId: 'c1',
        activityTypeId: activityTypeId,
        typeName: 'Tipo',
        name: name,
        date: date,
        points: points,
        note: note,
        globalCauseId: globalCauseId,
      ),
    );
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    calls.add('attendance');
    attendance = (clubId: clubId, activityId: activityId, members: presentMemberIds);
    if (attendanceFailure case final failure?) return Result.failure(failure);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async => throw UnimplementedError();

  @override
  Future<Result<Activity>> byId(String id) async => throw UnimplementedError();

  @override
  Future<Result<void>> cancel(String id) async => throw UnimplementedError();

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => throw UnimplementedError();
}

ActivityDraft _draft({
  String? id,
  Set<String> participants = const {'m1', 'm2'},
  String? note,
  String? causeId,
}) => ActivityDraft(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  name: 'Reunião de setembro',
  date: DateTime(2026, 9, 3),
  points: 10,
  participantIds: participants,
  note: note,
  globalCauseId: causeId,
);

void main() {
  test('sem id, cria a participação', () async {
    final repository = _FakeRepository();
    final result = await SaveActivity(repository)(_draft());

    expect(result, isA<Success<String>>());
    expect(repository.created, isNotNull);
    expect(repository.updated, isNull);
  });

  test('com id, altera a participação', () async {
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft(id: 'a1'));

    expect(repository.updated?.id, 'a1');
    expect(repository.created, isNull);
  });

  test('devolve o id da participação criada', () async {
    final result = await SaveActivity(_FakeRepository())(_draft());

    expect((result as Success<String>).value, 'criada');
  });

  test('devolve o mesmo id na alteração', () async {
    final result = await SaveActivity(_FakeRepository())(_draft(id: 'a1'));

    expect((result as Success<String>).value, 'a1');
  });

  test('grava a participação **antes** da presença', () async {
    // A ordem não é estilo: o id que a presença referencia só existe depois da
    // primeira gravação. Invertida, a criação seria impossível.
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft());

    expect(repository.calls, ['create', 'attendance']);
  });

  test('a presença é gravada com o id da participação recém-criada', () async {
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft());

    expect(repository.attendance?.activityId, 'criada');
    expect(repository.attendance?.members, {'m1', 'm2'});
  });

  test('lista de participantes vazia é válida e grava vazia', () async {
    // É o fluxo de duas etapas do clube: lançar a reunião antes, marcar quem veio
    // depois. Exigir um participante obrigaria a marcar alguém para poder salvar,
    // e um nome marcado por engano vale pontos.
    final repository = _FakeRepository();
    final result = await SaveActivity(repository)(_draft(participants: const {}));

    expect(result, isA<Success<String>>());
    expect(repository.attendance?.members, isEmpty);
  });

  test('desmarcar todos na edição grava a marcação vazia', () async {
    // Não é no-op: quem desmarca a sala inteira espera que a presença saia.
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft(id: 'a1', participants: const {}));

    expect(repository.calls, ['update', 'attendance']);
    expect(repository.attendance?.members, isEmpty);
  });

  test('falha na criação não tenta gravar a presença', () async {
    final repository = _FakeRepository(createFailure: const YearClosed('2025-2026'));
    final result = await SaveActivity(repository)(_draft());

    expect((result as Failed<String>).failure, isA<YearClosed>());
    expect(repository.calls, ['create']);
  });

  test('falha na alteração não tenta gravar a presença', () async {
    final repository = _FakeRepository(updateFailure: const NotFound('a participação'));
    final result = await SaveActivity(repository)(_draft(id: 'a1'));

    expect((result as Failed<String>).failure, isA<NotFound>());
    expect(repository.calls, ['update']);
  });

  test('falha só na presença devolve a falha, e a participação fica gravada', () async {
    // O secretário precisa saber que a presença não entrou. E o id não se perde:
    // ele reenvia, e o segundo envio altera em vez de criar outra participação.
    final repository = _FakeRepository(attendanceFailure: const NetworkFailure());
    final result = await SaveActivity(repository)(_draft());

    expect((result as Failed<String>).failure, isA<NetworkFailure>());
    expect(repository.created, isNotNull);
  });

  test('recusa participação com zero ponto, sem gravar nada', () async {
    final repository = _FakeRepository();
    final result = await SaveActivity(repository)(
      ActivityDraft(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Reunião',
        date: DateTime(2026, 9, 3),
        points: 0,
        participantIds: const {'m1'},
      ),
    );

    final failure = (result as Failed<String>).failure;
    expect(failure, isA<ValidationFailure>());
    expect((failure as FieldFailure).field, 'points');
    // Não chega ao repositório: nem a participação, nem a presença.
    expect(repository.calls, isEmpty);
  });

  test('apara os espaços do nome', () async {
    final repository = _FakeRepository();
    await SaveActivity(repository)(
      ActivityDraft(
        clubId: 'c1',
        activityTypeId: 't1',
        name: '  Reunião  ',
        date: DateTime(2026, 9, 3),
        points: 10,
        participantIds: const {},
      ),
    );

    expect(repository.created?.name, 'Reunião');
  });

  test('observação em branco vira nula', () async {
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft(note: '   '));

    expect(repository.created?.note, isNull);
  });

  test('observação preenchida é aparada e preservada', () async {
    final repository = _FakeRepository();
    await SaveActivity(repository)(_draft(note: '  trouxe o João  '));

    expect(repository.created?.note, 'trouxe o João');
  });

  test('a causa global é repassada como veio, inclusive nula', () async {
    // Nula é a maioria: reunião ordinária não serve causa nenhuma. Um valor
    // inventado aqui apareceria no extrato como se o clube o tivesse escolhido.
    final semCausa = _FakeRepository();
    await SaveActivity(semCausa)(_draft());
    expect(semCausa.created?.causeId, isNull);

    final comCausa = _FakeRepository();
    await SaveActivity(comCausa)(_draft(causeId: 'causa-5'));
    expect(comCausa.created?.causeId, 'causa-5');
  });
}
