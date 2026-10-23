import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/restore_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/update_activity_type.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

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

class _Publisher implements PublicSnapshotPublisher {
  _Publisher({this.fails = false});

  final bool fails;
  final List<(String, int)> calls = [];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year.startYear));
    if (fails) throw StateError('boom');
    return const Result<void>.success(null);
  }
}

class _Clubs implements ClubRepository {
  _Clubs({this.closed = const {}});

  final Set<int> closed;

  @override
  Future<Result<Club>> currentClub() async => const Result.success(_club);

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(
    closed.contains(year.startYear) ? YearStatus(year: year, closedAt: DateTime(2026, 7, 2)) : YearStatus.open(year),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Activity _activity(String id, DateTime date, {bool canceled = false}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Evento',
  name: 'X',
  date: date,
  points: 10,
  canceledAt: canceled ? DateTime(2026) : null,
);

class _Repo implements ActivityRepository {
  _Repo({this.old, this.attendanceFails = false, this.createFails = false, this.cancelFails = false});

  final Activity? old;
  final bool attendanceFails;
  final bool createFails;
  final bool cancelFails;

  @override
  Future<Result<Activity>> byId(String id) async =>
      old == null ? const Result.failure(NotFound('x')) : Result.success(old!);

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async => createFails ? const Result.failure(NetworkFailure()) : Result.success(_activity('new', date));

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async => Result.success(_activity(id, date));

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => attendanceFails ? const Result.failure(NetworkFailure()) : const Result.success(null);

  @override
  Future<Result<void>> cancel(String id) async =>
      cancelFails ? const Result.failure(NetworkFailure()) : const Result.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Types implements ActivityTypeRepository {
  _Types(this.types, {this.writeFails = false});

  final List<ActivityType> types;
  final bool writeFails;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async => Result.success(types);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => writeFails
      ? const Result.failure(NetworkFailure())
      : Result.success(ActivityType(id: 'n', clubId: clubId, name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => writeFails
      ? const Result.failure(NetworkFailure())
      : Result.success(ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<void>> restore(String id) async =>
      writeFails ? const Result.failure(NetworkFailure()) : const Result.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ActivityDraft _draft({String? id, DateTime? date, int points = 10}) => ActivityDraft(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  name: 'X',
  date: date ?? DateTime(2026, 8, 5),
  points: points,
  participantIds: const {'m1'},
);

DateTime _now() => DateTime(2026, 9, 10);

void main() {
  group('SaveActivity', () {
    test('should publish activity year after create', () async {
      final publisher = _Publisher();
      final r = await SaveActivity(_Repo(), clubs: _Clubs(), publisher: publisher)(_draft());
      expect(r, isA<Success<String>>());
      expect(publisher.calls, [('c1', 2026)]);
    });

    test('should publish once when edit keeps the year', () async {
      final publisher = _Publisher();
      final repo = _Repo(old: _activity('a1', DateTime(2026, 8, 1)));
      await SaveActivity(repo, clubs: _Clubs(), publisher: publisher)(_draft(id: 'a1'));
      expect(publisher.calls, [('c1', 2026)]);
    });

    test('should publish both years when edit changes the year', () async {
      final publisher = _Publisher();
      final repo = _Repo(old: _activity('a1', DateTime(2026, 8, 1)));
      await SaveActivity(repo, clubs: _Clubs(), publisher: publisher)(_draft(id: 'a1', date: DateTime(2025, 8, 1)));
      expect(publisher.calls, [('c1', 2025), ('c1', 2026)]);
    });

    test('should not publish when save fails', () async {
      final publisher = _Publisher();
      final closed = await SaveActivity(
        _Repo(),
        clubs: _Clubs(closed: {2026}),
        publisher: publisher,
      )(_draft());
      final zero = await SaveActivity(_Repo(), clubs: _Clubs(), publisher: publisher)(_draft(points: 0));
      final net = await SaveActivity(_Repo(createFails: true), clubs: _Clubs(), publisher: publisher)(_draft());
      expect((closed as Failed<String>).failure, isA<YearClosed>());
      expect((zero as Failed<String>).failure, isA<ValidationFailure>());
      expect((net as Failed<String>).failure, isA<NetworkFailure>());
      expect(publisher.calls, isEmpty);
    });

    test('should not publish when attendance fails', () async {
      final publisher = _Publisher();
      final r = await SaveActivity(_Repo(attendanceFails: true), clubs: _Clubs(), publisher: publisher)(_draft());
      expect((r as Failed<String>).failure, isA<NetworkFailure>());
      expect(publisher.calls, isEmpty);
    });

    test('should not publish without clubs', () async {
      final publisher = _Publisher();
      final r = await SaveActivity(_Repo(), publisher: publisher)(_draft());
      expect(r, isA<Success<String>>());
      expect(publisher.calls, isEmpty);
    });

    test('should keep save success when publish fails', () async {
      final publisher = _Publisher(fails: true);
      final r = await SaveActivity(_Repo(), clubs: _Clubs(), publisher: publisher)(_draft());
      expect((r as Success<String>).value, 'new');
      expect(publisher.calls, hasLength(1));
    });
  });

  group('CancelActivity', () {
    test('cancel should publish activity year', () async {
      final publisher = _Publisher();
      final repo = _Repo(old: _activity('a1', DateTime(2025, 9, 10)));
      final r = await CancelActivity(repo, publisher: publisher)('a1', club: _club);
      expect(r, isA<Success<void>>());
      expect(publisher.calls, [('c1', 2025)]);
    });

    test('cancel should not publish without club or on failure', () async {
      final publisher = _Publisher();
      final active = _activity('a1', DateTime(2026, 9, 10));
      await CancelActivity(_Repo(old: active), publisher: publisher)('a1');
      final already = await CancelActivity(
        _Repo(old: _activity('a1', DateTime(2026, 9, 10), canceled: true)),
        publisher: publisher,
      )('a1', club: _club);
      final failed = await CancelActivity(_Repo(old: active, cancelFails: true), publisher: publisher)(
        'a1',
        club: _club,
      );
      expect((already as Failed<void>).failure, isA<ValidationFailure>());
      expect((failed as Failed<void>).failure, isA<NetworkFailure>());
      expect(publisher.calls, isEmpty);
    });
  });

  group('type writes', () {
    test('type writes should publish current year', () async {
      final publisher = _Publisher();
      final repo = _Types(const []);
      await CreateActivityType(repo, publisher: publisher, now: _now)(
        clubId: 'c1',
        name: 'Novo',
        defaultPoints: 5,
        club: _club,
      );
      await UpdateActivityType(repo, publisher: publisher, now: _now)(
        clubId: 'c1',
        id: 't1',
        name: 'Editado',
        defaultPoints: 5,
        club: _club,
      );
      await RestoreActivityType(repo, publisher: publisher, now: _now)(clubId: 'c1', id: 't1', club: _club);
      expect(publisher.calls, [('c1', 2026), ('c1', 2026), ('c1', 2026)]);
    });

    test('type writes should not publish on failure or without club', () async {
      final publisher = _Publisher();
      final taken = _Types([const ActivityType(id: 't9', clubId: 'c1', name: 'Novo', defaultPoints: 5)]);
      final full = _Types([
        for (var i = 0; i < 20; i++) ActivityType(id: 'o$i', clubId: 'c1', name: 'Tipo $i', defaultPoints: 5),
      ]);
      final dup = await CreateActivityType(taken, publisher: publisher, now: _now)(
        clubId: 'c1',
        name: 'Novo',
        defaultPoints: 5,
        club: _club,
      );
      final long = await CreateActivityType(_Types(const []), publisher: publisher, now: _now)(
        clubId: 'c1',
        name: 'Outro',
        defaultPoints: 5,
        description: 'x' * 129,
        club: _club,
      );
      final cap = await RestoreActivityType(full, publisher: publisher, now: _now)(
        clubId: 'c1',
        id: 'z',
        club: _club,
      );
      final noClub = await CreateActivityType(_Types(const []), publisher: publisher, now: _now)(
        clubId: 'c1',
        name: 'Sem clube',
        defaultPoints: 5,
      );
      final failed = await UpdateActivityType(_Types(const [], writeFails: true), publisher: publisher, now: _now)(
        clubId: 'c1',
        id: 't1',
        name: 'Editado',
        defaultPoints: 5,
        club: _club,
      );
      expect((dup as Failed).failure, isA<Duplicate>());
      expect((long as Failed).failure, isA<ValidationFailure>());
      expect((cap as Failed).failure, isA<ActivityTypeLimitReached>());
      expect(noClub, isA<Success<ActivityType>>());
      expect((failed as Failed).failure, isA<NetworkFailure>());
      expect(publisher.calls, isEmpty);
    });
  });
}
