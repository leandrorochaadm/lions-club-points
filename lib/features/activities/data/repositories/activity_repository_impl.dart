import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

class ActivityTypeRepositoryImpl implements ActivityTypeRepository {
  const ActivityTypeRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  static Failure _duplicateName(String? field) =>
      const Duplicate('Já existe um tipo com este nome.', field: 'name');

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => guard(
    () async => (await _remote.listTypes(
      clubId,
      onlyOffered: onlyOffered,
    )).map((model) => model.toEntity()).toList(),
  );

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) => guard(
    () async => (await _remote.createType(
      clubId: clubId,
      name: name,
      defaultPoints: defaultPoints,
    )).toEntity(),
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
  }) => guard(
    () async => (await _remote.updateType(
      id: id,
      name: name,
      defaultPoints: defaultPoints,
    )).toEntity(),
    notFoundLabel: 'este tipo de atividade',
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<void>> archive(String id) => guard(
    () => _remote.archiveType(id),
    notFoundLabel: 'este tipo de atividade',
  );
}

class ActivityRepositoryImpl implements ActivityRepository {
  const ActivityRepositoryImpl(this._remote);

  final ActivityRemoteDataSource _remote;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) =>
      guard(
        () async => (await _remote.listByYear(
          clubId,
          year.startYear,
        )).map((model) => model.toEntity()).toList(),
      );

  @override
  Future<Result<Activity>> byId(String id) => guard(
    () async => (await _remote.byId(id)).toEntity(),
    notFoundLabel: 'esta atividade',
  );

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) => guard(
    () async => (await _remote.create(
      clubId: clubId,
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
    )).toEntity(),
    // O ano vem da data da atividade: é o ano dela que pode estar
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
  }) => guard(
    () async => (await _remote.update(
      id: id,
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
    )).toEntity(),
    notFoundLabel: 'esta atividade',
    year: LionsYear.fromDate(date).label,
  );

  @override
  Future<Result<void>> cancel(String id) =>
      guard(() => _remote.cancel(id), notFoundLabel: 'esta atividade');

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) => guard(
    () => _remote.attendanceOf(activityId),
    notFoundLabel: 'esta atividade',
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
    notFoundLabel: 'esta atividade',
  );
}
