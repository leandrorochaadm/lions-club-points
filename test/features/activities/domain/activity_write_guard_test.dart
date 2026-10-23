import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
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
final _blocked = _club.copyWith(blockedAt: DateTime(2026));

class _Clubs implements ClubRepository {
  _Clubs({this.club = _club, this.clubFailure, this.yearFailure, this.statuses = const {}});

  final Club club;
  final Failure? clubFailure;
  final Failure? yearFailure;
  final Map<int, YearStatus> statuses;
  final List<String> calls = [];

  @override
  Future<Result<Club>> currentClub() async {
    calls.add('club');
    if (clubFailure case final f?) return Result.failure(f);
    return Result.success(club);
  }

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async {
    calls.add('year:${year.startYear}');
    if (yearFailure case final f?) return Result.failure(f);
    return Result.success(statuses[year.startYear] ?? YearStatus.open(year));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Repo implements ActivityRepository {
  _Repo({this.old});

  final Activity? old;
  final List<String> calls = [];

  @override
  Future<Result<Activity>> byId(String id) async {
    calls.add('byId');
    if (old == null) return const Result.failure(NotFound('x'));
    return Result.success(old!);
  }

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
    return Result.success(_activity('new', date));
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
    return Result.success(_activity(id, date));
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    calls.add('attendance');
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> cancel(String id) async {
    calls.add('cancel');
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Activity _activity(String id, DateTime date) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Evento',
  name: 'X',
  date: date,
  points: 10,
);

ActivityDraft _draft({String? id, DateTime? date}) => ActivityDraft(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  name: 'X',
  date: date ?? DateTime(2026, 9, 10),
  points: 10,
  participantIds: const {'m1'},
);

YearStatus _closed(int start) => YearStatus(year: LionsYear(start), closedAt: DateTime(2026, 7, 2));

void main() {
  group('SaveActivity', () {
    test('should create when club active and year open', () async {
      final repo = _Repo();
      final clubs = _Clubs();
      final r = await SaveActivity(repo, clubs: clubs)(_draft());
      expect(r, isA<Success<String>>());
      expect(clubs.calls, ['club', 'year:2026']);
      expect(repo.calls, ['create', 'attendance']);
    });

    test('should refuse with ClubBlocked before reading year status', () async {
      final repo = _Repo();
      final clubs = _Clubs(club: _blocked);
      final r = await SaveActivity(repo, clubs: clubs)(_draft());
      expect((r as Failed<String>).failure, isA<ClubBlocked>());
      expect(clubs.calls, ['club']);
      expect(repo.calls, isEmpty);
    });

    test('should refuse with YearClosed when new date year is closed', () async {
      final repo = _Repo();
      final clubs = _Clubs(statuses: {2026: _closed(2026)});
      final r = await SaveActivity(repo, clubs: clubs)(_draft());
      final failure = (r as Failed<String>).failure;
      expect(failure, isA<YearClosed>());
      expect((failure as YearClosed).year, '2026-2027');
      expect(repo.calls, isEmpty);
    });

    test('should save when year was reopened', () async {
      final status = YearStatus(
        year: const LionsYear(2026),
        closedAt: DateTime(2026, 7, 2),
        reopenedAt: DateTime(2026, 7, 3),
      );
      final r = await SaveActivity(_Repo(), clubs: _Clubs(statuses: {2026: status}))(_draft());
      expect(r, isA<Success<String>>());
    });

    test('should refuse when old date year is closed', () async {
      final repo = _Repo(old: _activity('a1', DateTime(2025, 9, 1)));
      final clubs = _Clubs(statuses: {2025: _closed(2025)});
      final r = await SaveActivity(repo, clubs: clubs)(_draft(id: 'a1'));
      final failure = (r as Failed<String>).failure;
      expect((failure as YearClosed).year, '2025-2026');
      expect(clubs.calls, ['club', 'year:2026', 'year:2025']);
      expect(repo.calls, ['byId']);
    });

    test('should read year status once when both dates share the year', () async {
      final repo = _Repo(old: _activity('a1', DateTime(2026, 8, 1)));
      final clubs = _Clubs();
      final r = await SaveActivity(repo, clubs: clubs)(_draft(id: 'a1'));
      expect(r, isA<Success<String>>());
      expect(clubs.calls.where((c) => c.startsWith('year')), ['year:2026']);
      expect(repo.calls, ['byId', 'update', 'attendance']);
    });

    test('should propagate byId failure without writing', () async {
      final repo = _Repo();
      final r = await SaveActivity(repo, clubs: _Clubs())(_draft(id: 'a1'));
      expect((r as Failed<String>).failure, isA<NotFound>());
      expect(repo.calls, ['byId']);
    });

    test('should propagate club/year read failure without writing', () async {
      final repo = _Repo();
      final a = await SaveActivity(repo, clubs: _Clubs(clubFailure: const NetworkFailure()))(_draft());
      final b = await SaveActivity(repo, clubs: _Clubs(yearFailure: const NetworkFailure()))(_draft());
      expect((a as Failed<String>).failure, isA<NetworkFailure>());
      expect((b as Failed<String>).failure, isA<NetworkFailure>());
      expect(repo.calls, isEmpty);
    });

    test('should skip the guard without clubs', () async {
      final repo = _Repo();
      final r = await SaveActivity(repo)(_draft());
      expect(r, isA<Success<String>>());
    });
  });

  group('CancelActivity', () {
    final activity = _activity('a1', DateTime(2026, 9, 10));

    test('cancel should refuse when club blocked', () async {
      final repo = _Repo(old: activity);
      final r = await CancelActivity(repo)('a1', club: _blocked);
      expect((r as Failed<void>).failure, isA<ClubBlocked>());
      expect(repo.calls, ['byId']);
    });

    test('cancel should apply WriteGuard to activity year', () async {
      final repo = _Repo(old: activity);
      final closed = await CancelActivity(repo)('a1', club: _club, status: _closed(2026));
      expect((closed as Failed<void>).failure, isA<YearClosed>());

      final reopened = YearStatus(
        year: const LionsYear(2026),
        closedAt: DateTime(2026, 7, 2),
        reopenedAt: DateTime(2026, 7, 3),
      );
      expect(await CancelActivity(repo)('a1', club: _club, status: reopened), isA<Success<void>>());
      expect(await CancelActivity(repo)('a1', club: _club), isA<Success<void>>());

      final other = await CancelActivity(repo)('a1', club: _club, status: _closed(2025));
      expect((other as Failed<void>).failure, isA<UnexpectedFailure>());
      expect(repo.calls.where((c) => c == 'cancel').length, 2);
    });

    test('cancel should work without club (legacy callers)', () async {
      final repo = _Repo(old: activity);
      expect(await CancelActivity(repo)('a1'), isA<Success<void>>());
    });
  });
}
