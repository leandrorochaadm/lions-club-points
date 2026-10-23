import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/score_calculator.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';

class _Sources implements RankingSourceRepository {
  final List<String> calls = [];
  Failure? membersFailure;
  Failure? accessesFailure;
  Failure? termsFailure;
  List<Member> memberList = [];
  List<ClubAccess> accessList = [];
  List<Term> termList = [];

  @override
  Future<Result<List<Member>>> members(String clubId) async {
    calls.add('members');
    final f = membersFailure;
    return f == null ? Result.success(memberList) : Result.failure(f);
  }

  @override
  Future<Result<Member>> member(String memberId) async {
    calls.add('member');
    final found = memberList.where((m) => m.id == memberId).firstOrNull;
    return found == null ? const Result.failure(NotFound('o associado')) : Result.success(found);
  }

  @override
  Future<Result<List<ClubAccess>>> accesses(String clubId) async {
    calls.add('accesses');
    final f = accessesFailure;
    return f == null ? Result.success(accessList) : Result.failure(f);
  }

  @override
  Future<Result<List<Term>>> terms(String clubId, LionsYear year) async {
    calls.add('terms');
    final f = termsFailure;
    return f == null ? Result.success(termList) : Result.failure(f);
  }
}

class _Activities implements ActivityRepository {
  final List<String> clubs = [];
  Failure? failure;
  List<Activity> list = [];

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async {
    clubs.add(clubId);
    final f = failure;
    return f == null ? Result.success(list) : Result.failure(f);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Attendances implements AttendanceRepository {
  final List<String> clubs = [];
  Failure? failure;
  List<Attendance> list = [];

  @override
  Future<Result<List<Attendance>>> attendancesOfYear(String clubId, LionsYear year) async {
    clubs.add(clubId);
    final f = failure;
    return f == null ? Result.success(list) : Result.failure(f);
  }
}

Member _member(String id, String first, {bool active = true}) =>
    Member(id: id, clubId: 'c1', firstName: first, lastName: 'Silva', active: active);

Activity _activity(String id, int points, {DateTime? date, DateTime? canceledAt}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião',
  name: 'Atividade $id',
  date: date ?? DateTime(2026, 8, 10),
  points: points,
  canceledAt: canceledAt,
);

void main() {
  final now = DateTime(2026, 9, 10);
  late _Sources sources;
  late _Activities activities;
  late _Attendances attendances;
  late ComputeScores compute;

  setUp(() {
    sources = _Sources()
      ..memberList = [
        _member('m1', 'Ana'),
        _member('m2', 'Bia'),
        _member('m3', 'Caio', active: false),
        _member('m4', 'Davi'),
      ];
    activities = _Activities()
      ..list = [
        _activity('a1', 5),
        _activity('a2', 10, canceledAt: DateTime(2026, 8, 12)),
      ];
    attendances = _Attendances()
      ..list = [
        const Attendance(activityId: 'a1', memberId: 'm1'),
        const Attendance(activityId: 'a1', memberId: 'm1'),
        const Attendance(activityId: 'a2', memberId: 'm1'),
        const Attendance(activityId: 'a1', memberId: 'm3'),
      ];
    compute = ComputeScores(
      sources: sources,
      activities: activities,
      attendances: attendances,
      now: () => now,
    );
  });

  group('scores', () {
    test('current year matches ScoreCalculator with the same lists', () async {
      sources.accessList = [
        const ClubAccess(
          id: 'x1',
          clubId: 'c1',
          role: ClubRole.president,
          memberId: 'm2',
          memberName: 'Bia Silva',
          authUserId: 'u1',
        ),
      ];
      final result = await compute.scores('c1', const LionsYear(2026));

      final expected = ScoreCalculator.scores(
        year: const LionsYear(2026),
        current: const LionsYear(2026),
        members: sources.memberList,
        activities: activities.list,
        attendances: attendances.list,
        accesses: sources.accessList,
        terms: const [],
      );
      expect(result.valueOrNull, expected);
      final byId = {for (final s in result.valueOrNull!) s.memberId: s};
      expect(byId.keys, ['m1', 'm4']);
      expect(byId['m1']!.points, 5);
      expect(byId['m1']!.participations, 1);
      expect(byId['m4']!.points, 0);
    });

    test('past year does not read accesses and drops the term member', () async {
      sources.termList = [
        const Term(clubId: 'c1', year: LionsYear(2025), role: ClubRole.president, memberId: 'm1'),
      ];
      activities.list = [_activity('a1', 5, date: DateTime(2025, 8, 10))];
      final result = await compute.scores('c1', const LionsYear(2025));

      expect(sources.calls, isNot(contains('accesses')));
      expect(result.valueOrNull!.map((s) => s.memberId), ['m2', 'm4']);
    });

    test('each failing read returns that failure', () async {
      sources.membersFailure = const NetworkFailure();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const NetworkFailure());

      sources.membersFailure = null;
      sources.accessesFailure = const PermissionDenied();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const PermissionDenied());

      sources.accessesFailure = null;
      sources.termsFailure = const NetworkFailure();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const NetworkFailure());

      sources.termsFailure = null;
      activities.failure = const PermissionDenied();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const PermissionDenied());

      activities.failure = null;
      attendances.failure = const NetworkFailure();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const NetworkFailure());
    });

    test('with two failures the first in the fixed order wins', () async {
      sources.termsFailure = const PermissionDenied();
      attendances.failure = const NetworkFailure();
      expect((await compute.scores('c1', const LionsYear(2026))).failureOrNull, const PermissionDenied());
    });
  });

  group('statement', () {
    test('uses the member club and orders by date then name', () async {
      activities.list = [
        _activity('a1', 5, date: DateTime(2026, 8, 10)),
        _activity('a3', 3, date: DateTime(2026, 8, 1)),
      ];
      attendances.list = [
        const Attendance(activityId: 'a1', memberId: 'm1'),
        const Attendance(activityId: 'a3', memberId: 'm1'),
      ];
      final statement = (await compute.statement('m1', const LionsYear(2026))).valueOrNull!;

      expect(activities.clubs, ['c1']);
      expect(attendances.clubs, ['c1']);
      expect(statement.memberName, 'Ana Silva');
      expect(statement.position, isNull);
      expect(statement.entries.map((e) => e.points), [3, 5]);
    });

    test('unknown member is NotFound without reading activities', () async {
      final result = await compute.statement('zzz', const LionsYear(2026));

      expect(result.failureOrNull, isA<NotFound>());
      expect(activities.clubs, isEmpty);
    });

    test('works for an inactive member', () async {
      final result = await compute.statement('m3', const LionsYear(2026));

      expect(result.valueOrNull!.entries, hasLength(1));
    });
  });
}
