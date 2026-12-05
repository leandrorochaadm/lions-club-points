import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

class ActivityTypeRepositoryImpl implements ActivityTypeRepository, ActivityTypeStreakWriter {
  const ActivityTypeRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  static Failure _duplicateName(String? field) => const Duplicate('Já existe um tipo com este nome.', field: 'name');

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => guard(
    // A ordem é aplicada pelo **domínio**. O `order('name')` da consulta continua
    // lá e não é redundante: ele torna a ordem estável já na resposta do banco, e
    // esta linha é o que a garante — mesmo que a colação do Postgres discorde do
    // `compareTo` do Dart num nome que o clube digitou com acento ou minúscula.
    () async => ActivityType.sortedByName(
      (await _remote.listTypes(
        clubId,
        onlyOffered: onlyOffered,
      )).map((model) => model.toEntity()),
    ),
  );

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) => guard(
    () async => (await _remote.createType(
      clubId: clubId,
      name: name,
      description: description,
      defaultPoints: defaultPoints,
    )).toEntity(),
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) => guard(
    () async => (await _remote.updateType(
      id: id,
      name: name,
      description: description,
      defaultPoints: defaultPoints,
    )).toEntity(),
    notFoundLabel: 'este tipo de participação',
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<void>> archive(String id) => guard(
    () => _remote.archiveType(id),
    notFoundLabel: 'este tipo de participação',
  );

  @override
  Future<Result<void>> restore(String id) => guard(
    () => _remote.restoreType(id),
    notFoundLabel: 'este tipo de participação',
  );

  // REQ-082
  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) => guard(
    () => _remote.setTypeCountsForStreak(id: id, value: value),
    notFoundLabel: 'este tipo de participação',
  );
}

class GlobalCauseRepositoryImpl implements GlobalCauseRepository {
  const GlobalCauseRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  @override
  Future<Result<List<GlobalCause>>> list() => guard(
    // A ordem é aplicada pelo **domínio**, não pelo `order by` da consulta. O
    // `order by name` continua lá e não é redundante: ele torna a ordem estável
    // já na resposta do banco, e esta linha é o que a garante — mesmo que a
    // colação do Postgres discorde do `compareTo` do Dart num nome acentuado.
    () async => GlobalCause.sortedByName(
      (await _remote.listGlobalCauses()).map((model) => model.toEntity()),
    ),
  );
}

class ActivityRepositoryImpl implements ActivityRepository, ActivityDateRangeWriter {
  const ActivityRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) => guard(
    () async => (await _remote.listByYear(
      clubId,
      year.startYear,
    )).map((model) => model.toEntity()).toList(),
  );

  @override
  Future<Result<Activity>> byId(String id) => guard(
    () async => (await _remote.byId(id)).toEntity(),
    notFoundLabel: 'esta participação',
  );

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => guard(
    () async => (await _remote.create(
      clubId: clubId,
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
    )).toEntity(),
    // O ano vem da data da participação: é o ano dela que pode estar
    // encerrado, não o de hoje.
    year: LionsYear.fromDate(date).label,
  );

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => guard(
    () async => (await _remote.update(
      id: id,
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
    )).toEntity(),
    notFoundLabel: 'esta participação',
    year: LionsYear.fromDate(date).label,
  );

  // REQ-051
  @override
  Future<Result<Activity>> createWithDateRange({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) => guard(
    () async => (await _remote.create(
      clubId: clubId,
      activityTypeId: activityTypeId,
      name: name,
      date: startDate,
      endDate: endDate,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
    )).toEntity(),
    year: LionsYear.fromDate(startDate).label,
  );

  // REQ-051
  @override
  Future<Result<Activity>> updateWithDateRange({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) => guard(
    () async => (await _remote.update(
      id: id,
      activityTypeId: activityTypeId,
      name: name,
      date: startDate,
      endDate: endDate,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
    )).toEntity(),
    notFoundLabel: 'esta participação',
    year: LionsYear.fromDate(startDate).label,
  );

  @override
  Future<Result<void>> cancel(String id) => guard(() => _remote.cancel(id), notFoundLabel: 'esta participação');

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) => guard(
    () => _remote.attendanceOf(activityId),
    notFoundLabel: 'esta participação',
  );

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) => guard(
    () => _remote.saveAttendance(
      clubId: clubId,
      activityId: activityId,
      presentMemberIds: presentMemberIds,
    ),
    notFoundLabel: 'esta participação',
  );
}
