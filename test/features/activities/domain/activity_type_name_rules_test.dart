import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/update_activity_type.dart';

class _Repo implements ActivityTypeRepository {
  _Repo({this.types = const [], this.listFailure});

  final List<ActivityType> types;
  final Failure? listFailure;
  int lists = 0;
  int creates = 0;
  int updates = 0;
  String? updatedId;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async {
    lists++;
    if (listFailure case final f?) return Result.failure(f);
    return Result.success(types);
  }

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    creates++;
    return Result.success(
      ActivityType(id: 'new', clubId: clubId, name: name, defaultPoints: defaultPoints, description: description),
    );
  }

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    updates++;
    updatedId = id;
    return Result.success(
      ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints, description: description),
    );
  }

  @override
  Future<Result<void>> archive(String id) async => throw UnimplementedError();

  @override
  Future<Result<void>> restore(String id) async => throw UnimplementedError();
}

List<ActivityType> _full() => [
  for (var i = 0; i < 20; i++) ActivityType(id: 't$i', clubId: 'c1', name: 'Tipo $i', defaultPoints: 5),
];

Failure _failure<T>(Result<T> r) => (r as Failed<T>).failure;

void main() {
  group('CreateActivityType', () {
    test('should refuse blank name without listing', () async {
      final repo = _Repo();
      final r = await CreateActivityType(repo)(clubId: 'c1', name: '  ', defaultPoints: 5);
      expect((_failure(r) as FieldFailure).field, 'name');
      expect(repo.lists, 0);
    });

    test('should accept description with 128 chars', () async {
      final repo = _Repo();
      final r = await CreateActivityType(repo)(
        clubId: 'c1',
        name: 'A',
        defaultPoints: 5,
        description: 'x' * 128,
      );
      expect(r, isA<Success<ActivityType>>());
    });

    test('should refuse description with 129 chars', () async {
      final repo = _Repo();
      final r = await CreateActivityType(repo)(
        clubId: 'c1',
        name: 'A',
        defaultPoints: 5,
        description: 'x' * 129,
      );
      expect(_failure(r).message, S.typeDescriptionTooLong);
      expect(repo.creates, 0);
    });

    test('should refuse duplicated name', () async {
      final repo = _Repo(
        types: [const ActivityType(id: 't1', clubId: 'c1', name: 'Evento', defaultPoints: 5)],
      );
      final r = await CreateActivityType(repo)(clubId: 'c1', name: 'Evento', defaultPoints: 5);
      expect(_failure(r), isA<Duplicate>());
      expect(_failure(r).message, S.activityTypeNameTaken);
      expect(repo.creates, 0);
    });

    test('should check duplicate before limit', () async {
      final repo = _Repo(types: _full());
      final r = await CreateActivityType(repo)(clubId: 'c1', name: 'Tipo 3', defaultPoints: 5);
      expect(_failure(r), isA<Duplicate>());
    });

    test('should accept name differing only in case', () async {
      final repo = _Repo(
        types: [const ActivityType(id: 't1', clubId: 'c1', name: 'Evento', defaultPoints: 5)],
      );
      final r = await CreateActivityType(repo)(clubId: 'c1', name: 'evento', defaultPoints: 5);
      expect(r, isA<Success<ActivityType>>());
    });

    test('should propagate list failure', () async {
      final r = await CreateActivityType(_Repo(listFailure: const NetworkFailure()))(
        clubId: 'c1',
        name: 'A',
        defaultPoints: 5,
      );
      expect(_failure(r), isA<NetworkFailure>());
    });
  });

  group('UpdateActivityType', () {
    final existing = [
      const ActivityType(id: 't1', clubId: 'c1', name: 'Reunião', defaultPoints: 5),
      const ActivityType(id: 't2', clubId: 'c1', name: 'Evento', defaultPoints: 5),
    ];

    test('update should ignore own id', () async {
      final repo = _Repo(types: existing);
      final r = await UpdateActivityType(repo)(clubId: 'c1', id: 't1', name: 'Reunião', defaultPoints: 8);
      expect(r, isA<Success<ActivityType>>());
      expect(repo.updatedId, 't1');
    });

    test('update should refuse other type name', () async {
      final repo = _Repo(types: existing);
      final r = await UpdateActivityType(repo)(clubId: 'c1', id: 't1', name: 'Evento', defaultPoints: 8);
      expect(_failure(r), isA<Duplicate>());
      expect(repo.updates, 0);
    });

    test('update should not apply the limit', () async {
      final repo = _Repo(types: _full());
      final r = await UpdateActivityType(repo)(clubId: 'c1', id: 't1', name: 'Novo nome', defaultPoints: 8);
      expect(r, isA<Success<ActivityType>>());
    });

    test('update should refuse zero points', () async {
      final repo = _Repo(types: existing);
      final r = await UpdateActivityType(repo)(clubId: 'c1', id: 't1', name: 'A', defaultPoints: 0);
      expect((_failure(r) as FieldFailure).field, 'points');
      expect(repo.lists, 0);
    });

    test('update should propagate list failure', () async {
      final r = await UpdateActivityType(_Repo(listFailure: const NetworkFailure()))(
        clubId: 'c1',
        id: 't1',
        name: 'A',
        defaultPoints: 5,
      );
      expect(_failure(r), isA<NetworkFailure>());
    });
  });
}
