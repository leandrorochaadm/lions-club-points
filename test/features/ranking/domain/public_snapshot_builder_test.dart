import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/public_snapshot_builder.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube Modelo',
  city: 'Cidade',
  state: 'RO',
  division: 'A',
  district: 'LC-1',
  cnpj: '',
  address: '',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'modelo-7k2m',
);

Activity _activity(String id, int points) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Tipo',
  name: 'Atividade $id',
  date: DateTime(2026, 8, 10),
  points: points,
);

void main() {
  test('club carries id, name, table and years', () {
    final table = PointsTable.from(const [PointsTableRow(name: 'Reunião', points: 5)]);
    final snapshot = PublicSnapshotBuilder.club(club: _club, pointsTable: table, years: const [_year]);

    expect(snapshot.clubId, 'c1');
    expect(snapshot.name, 'Lions Clube Modelo');
    expect(snapshot.pointsTable, table);
    expect(snapshot.years, const [_year]);
  });

  test('year builds statements only for members in scores, with ranking position', () {
    const scores = [
      MemberScore(memberId: 'a', fullName: 'Ana', points: 10, participations: 1),
      MemberScore(memberId: 'b', fullName: 'Bia', points: 20, participations: 1),
    ];
    final snapshot = PublicSnapshotBuilder.year(
      clubId: 'c1',
      year: _year,
      status: YearStatus.open(_year),
      scores: scores,
      activities: [_activity('x', 10), _activity('y', 20)],
      attendances: const [
        Attendance(activityId: 'x', memberId: 'a'),
        Attendance(activityId: 'y', memberId: 'b'),
        Attendance(activityId: 'y', memberId: 'officer'),
      ],
    );

    expect(snapshot.statements.keys, unorderedEquals(['a', 'b']));
    expect(snapshot.statements['b']!.position, 1);
    expect(snapshot.statements['a']!.position, 2);
    expect(snapshot.statements['a']!.total, 10);
    expect(snapshot.scores, scores);
    expect(snapshot.clubId, 'c1');
  });

  test('tied members share the position', () {
    const scores = [
      MemberScore(memberId: 'a', fullName: 'Ana', points: 10, participations: 1),
      MemberScore(memberId: 'b', fullName: 'Bia', points: 10, participations: 1),
    ];
    final snapshot = PublicSnapshotBuilder.year(
      clubId: 'c1',
      year: _year,
      status: YearStatus.open(_year),
      scores: scores,
      activities: [_activity('x', 10)],
      attendances: const [
        Attendance(activityId: 'x', memberId: 'a'),
        Attendance(activityId: 'x', memberId: 'b'),
      ],
    );

    expect(snapshot.statements['a']!.position, 1);
    expect(snapshot.statements['b']!.position, 1);
  });

  test('empty scores give empty statements', () {
    final snapshot = PublicSnapshotBuilder.year(
      clubId: 'c1',
      year: _year,
      status: YearStatus.open(_year),
      scores: const [],
      activities: const [],
      attendances: const [],
    );

    expect(snapshot.statements, isEmpty);
  });
}
