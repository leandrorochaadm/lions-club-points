import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:pocketbase/pocketbase.dart';

const _year = LionsYear(2026);

RecordModel _record(String collection, Map<String, dynamic> data) => RecordModel.fromJson({
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2026-01-01 00:00:00.000Z',
  'updated': '2026-01-01 00:00:00.000Z',
  ...data,
});

void main() {
  test('public_club round-trips through the record', () {
    const snapshot = PublicClubSnapshot(
      clubId: 'c1',
      name: 'Modelo',
      pointsTable: PointsTable(
        rows: [PointsTableRow(name: 'Reunião', points: 5, description: 'Mensal')],
      ),
      years: [_year, LionsYear(2025)],
    );

    final json = PublicClubSnapshotModel.fromEntity(snapshot).toJson();
    final back = PublicClubSnapshotModel.fromRecord(_record('public_club', json)).toEntity();

    expect(json['club'], 'c1');
    expect(back, snapshot);
  });

  test('public_year round-trips with statements, position and closed status', () {
    final snapshot = PublicYearSnapshot(
      clubId: 'c1',
      year: _year,
      status: YearStatus(year: _year, closedAt: DateTime.utc(2027, 6, 30)),
      scores: const [MemberScore(memberId: 'a', fullName: 'Ana', points: 5, participations: 1)],
      statements: {
        'a': Statement(
          memberId: 'a',
          memberName: 'Ana',
          year: _year,
          position: 1,
          entries: [
            StatementEntry(date: DateTime.utc(2026, 8, 10), label: 'Reunião', points: 5, note: 'n', cause: 'c'),
          ],
        ),
      },
    );

    final json = PublicYearSnapshotModel.fromEntity(snapshot).toJson();
    final back = PublicYearSnapshotModel.fromRecord(_record('public_year', json)).toEntity();

    expect(json['lions_year'], 2026);
    expect(back.statements['a']!.position, 1);
    expect(back.statements['a']!.entries.single.cause, 'c');
    expect(back.status.isClosed, isTrue);
    expect(back.scores, snapshot.scores);
  });

  test('empty or missing json fields become empty collections', () {
    final club = PublicClubSnapshotModel.fromRecord(_record('public_club', {'club': 'c1', 'name': 'M'}));
    final year = PublicYearSnapshotModel.fromRecord(
      _record('public_year', {'club': 'c1', 'lions_year': 2026, 'status': null, 'scores': '', 'statements': null}),
    );

    expect(club.toEntity().years, isEmpty);
    expect(club.toEntity().pointsTable.isEmpty, isTrue);
    expect(year.toEntity().scores, isEmpty);
    expect(year.toEntity().statements, isEmpty);
    expect(year.toEntity().status.isClosed, isFalse);
  });

  test('the points table comes back alphabetical', () {
    final club = PublicClubSnapshotModel.fromRecord(
      _record('public_club', {
        'club': 'c1',
        'name': 'M',
        'points_table': [
          {'name': 'Zeta', 'points': 1},
          {'name': 'Alfa', 'points': 2},
        ],
        'years': [2026],
      }),
    );

    expect(club.toEntity().pointsTable.rows.map((r) => r.name), ['Alfa', 'Zeta']);
  });
}
