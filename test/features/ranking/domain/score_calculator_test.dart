import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/score_calculator.dart';

const _year = LionsYear(2026);
const _past = LionsYear(2025);

Member _member(String id, {bool active = true}) =>
    Member(id: id, clubId: 'c1', firstName: 'Nome', lastName: id, active: active);

Activity _activity(
  String id, {
  DateTime? date,
  int points = 10,
  bool canceled = false,
  String? name,
  String? note,
  String? cause,
}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Tipo',
  name: name ?? 'Atividade $id',
  date: date ?? DateTime(2026, 8, 10),
  points: points,
  canceledAt: canceled ? DateTime(2026, 9, 1) : null,
  note: note,
  globalCauseName: cause,
);

ClubAccess _access(String memberId, ClubRole role) => ClubAccess(
  id: 'acc-$memberId',
  clubId: 'c1',
  role: role,
  memberId: memberId,
  memberName: memberId,
  authUserId: 'u-$memberId',
);

Term _term(String memberId, LionsYear year, ClubRole role) =>
    Term(clubId: 'c1', year: year, role: role, memberId: memberId);

Attendance _att(String activityId, String memberId) => Attendance(activityId: activityId, memberId: memberId);

List<MemberScore> _scores({
  LionsYear year = _year,
  LionsYear current = _year,
  List<Member> members = const [],
  List<Activity> activities = const [],
  List<Attendance> attendances = const [],
  List<ClubAccess> accesses = const [],
  List<Term> terms = const [],
}) => ScoreCalculator.scores(
  year: year,
  current: current,
  members: members,
  activities: activities,
  attendances: attendances,
  accesses: accesses,
  terms: terms,
);

void main() {
  group('scores', () {
    test('soma pontos e conta participações das atividades válidas do ano', () {
      final result = _scores(
        members: [_member('a')],
        activities: [_activity('x', points: 10), _activity('y', points: 5)],
        attendances: [_att('x', 'a'), _att('y', 'a')],
      );

      expect(result.single.points, 15);
      expect(result.single.participations, 2);
      expect(result.single.fullName, 'Nome a');
    });

    test('associado inativo fica fora do ranking', () {
      final result = _scores(
        members: [_member('a', active: false), _member('b')],
        activities: [_activity('x')],
        attendances: [_att('x', 'a')],
      );

      expect(result.map((s) => s.memberId), ['b']);
    });

    test('dirigente do ano corrente sai pelo acesso', () {
      final result = _scores(
        members: [_member('a'), _member('b')],
        accesses: [_access('a', ClubRole.president)],
      );

      expect(result.map((s) => s.memberId), ['b']);
    });

    test('acesso vivo não exclui ninguém de ano passado', () {
      final result = _scores(
        year: _past,
        members: [_member('a'), _member('b')],
        accesses: [_access('a', ClubRole.president)],
      );

      expect(result.map((s) => s.memberId), ['a', 'b']);
    });

    test('ano passado exclui pelo mandato daquele ano', () {
      final result = _scores(
        year: _past,
        members: [_member('a'), _member('b')],
        terms: [_term('a', _past, ClubRole.president)],
      );

      expect(result.map((s) => s.memberId), ['b']);
    });

    test('mandato de outro ano não exclui', () {
      final result = _scores(
        members: [_member('a'), _member('b')],
        terms: [_term('a', _past, ClubRole.president)],
      );

      expect(result.map((s) => s.memberId), ['a', 'b']);
    });

    test('ano corrente une acesso e mandato', () {
      final result = _scores(
        members: [_member('a'), _member('b'), _member('c')],
        accesses: [_access('a', ClubRole.president)],
        terms: [_term('b', _year, ClubRole.secretary)],
      );

      expect(result.map((s) => s.memberId), ['c']);
    });

    test('atividade cancelada não soma', () {
      final result = _scores(
        members: [_member('a')],
        activities: [_activity('x', canceled: true)],
        attendances: [_att('x', 'a')],
      );

      expect(result.single.points, 0);
      expect(result.single.participations, 0);
    });

    test('atividade de outro ano não soma', () {
      final result = _scores(
        members: [_member('a')],
        activities: [_activity('x', date: DateTime(2026, 6, 30))],
        attendances: [_att('x', 'a')],
      );

      expect(result.single.points, 0);
      expect(result.single.participations, 0);
    });

    test('sem presença entra com zero', () {
      final result = _scores(members: [_member('a')], activities: [_activity('x')]);

      expect(result.single.points, 0);
      expect(result.single.participations, 0);
    });

    test('presença duplicada conta uma vez', () {
      final result = _scores(
        members: [_member('a')],
        activities: [_activity('x', points: 10)],
        attendances: [_att('x', 'a'), _att('x', 'a')],
      );

      expect(result.single.points, 10);
      expect(result.single.participations, 1);
    });

    test('presença sem atividade conhecida é ignorada', () {
      final result = _scores(
        members: [_member('a')],
        activities: [_activity('x')],
        attendances: [_att('desconhecida', 'a')],
      );

      expect(result.single.points, 0);
      expect(result.single.participations, 0);
    });

    test('sem associados devolve lista vazia', () {
      final result = _scores(
        activities: [_activity('x')],
        attendances: [_att('x', 'a')],
      );

      expect(result, isEmpty);
    });

    test('não ordena: a ordem é de Ranking.from', () {
      final result = _scores(
        members: [_member('c'), _member('a'), _member('b')],
        activities: [_activity('x')],
        attendances: [_att('x', 'b')],
      );

      expect(result.map((s) => s.memberId), ['c', 'a', 'b']);
    });
  });

  group('statement', () {
    Statement build(List<Activity> activities, List<Attendance> attendances, {String memberId = 'a'}) =>
        ScoreCalculator.statement(
          memberId: memberId,
          memberName: 'Nome $memberId',
          year: _year,
          activities: activities,
          attendances: attendances,
        );

    test('extrato ordena por data e depois nome', () {
      final statement = build(
        [
          _activity('1', date: DateTime(2026, 9, 5), name: 'Zeta'),
          _activity('2', date: DateTime(2026, 8, 1), name: 'beta'),
          _activity('3', date: DateTime(2026, 8, 1), name: 'Alfa'),
        ],
        [_att('1', 'a'), _att('2', 'a'), _att('3', 'a')],
      );

      expect(statement.entries.map((e) => e.label), ['Alfa', 'beta', 'Zeta']);
    });

    test('extrato só traz atividades válidas do ano', () {
      final statement = build(
        [
          _activity('1'),
          _activity('2', canceled: true),
          _activity('3', date: DateTime(2026, 6, 30)),
        ],
        [_att('1', 'a'), _att('2', 'a'), _att('3', 'a')],
      );

      expect(statement.entries, hasLength(1));
    });

    test('extrato copia nome, observação, causa e pontos', () {
      final activities = [
        _activity('1', name: 'Ação', points: 7, note: 'Obs', cause: 'Visão'),
        _activity('2', points: 3, date: DateTime(2026, 9, 1)),
      ];
      final attendances = [_att('1', 'a'), _att('2', 'a')];
      final statement = build(activities, attendances);

      final first = statement.entries.first;
      expect(first.label, 'Ação');
      expect(first.points, 7);
      expect(first.note, 'Obs');
      expect(first.cause, 'Visão');
      expect(statement.entries.last.cause, isNull);
      expect(statement.entries.last.note, isNull);

      final score = _scores(
        members: [_member('a')],
        activities: activities,
        attendances: attendances,
      ).single;
      expect(statement.total, score.points);
      expect(statement.participations, score.participations);
    });

    test('presença duplicada conta uma vez', () {
      final statement = build([_activity('1')], [_att('1', 'a'), _att('1', 'a')]);

      expect(statement.entries, hasLength(1));
    });

    test('extrato vazio sem presença', () {
      final statement = build([_activity('1')], [_att('1', 'b')]);

      expect(statement.isEmpty, isTrue);
      expect(statement.position, isNull);
      expect(statement.memberName, 'Nome a');
      expect(statement.year, _year);
    });

    test('extrato não filtra dirigente nem inativo', () {
      final statement = build([_activity('1', points: 4)], [_att('1', 'a')]);

      expect(statement.total, 4);
    });
  });
}
