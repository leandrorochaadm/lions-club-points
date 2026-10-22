import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/data/models/club_access_model.dart';
import 'package:lions_club_points/features/club/data/models/term_model.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

RecordModel _record(Map<String, dynamic> data) => RecordModel(data);

void main() {
  test('ClubAccessModel reads the member name from expand', () {
    final entity = ClubAccessModel.fromRecord(
      _record({
        'id': 'a1',
        'club': 'c1',
        'role': 'president',
        'member': 'm1',
        'user': 'u1',
        'expand': {
          'member': {'first_name': 'Ana', 'last_name': 'Costa'},
        },
      }),
    ).toEntity();

    expect(entity.memberName, 'Ana Costa');
    expect(entity.role, ClubRole.president);
    expect(entity.authUserId, 'u1');
  });

  test('ClubAccessModel without expand has an empty name', () {
    final model = ClubAccessModel.fromRecord(
      _record({'id': 'a1', 'club': 'c1', 'role': 'president', 'member': 'm1', 'user': 'u1'}),
    );

    expect(model.memberName, '');
  });

  test('TermModel maps year and role', () {
    final entity = TermModel.fromRecord(
      _record({'club': 'c1', 'lions_year': 2025, 'role': 'president', 'member': 'm1'}),
    ).toEntity();

    expect(entity.year, const LionsYear(2025));
    expect(entity.role, ClubRole.president);
    expect(entity.memberId, 'm1');
  });

  test('PointsTableRowModel.fromRecord turns an empty description into null', () {
    final empty = PointsTableRowModel.fromRecord(_record({'name': 'A', 'description': '', 'default_points': 3}));
    final filled = PointsTableRowModel.fromRecord(_record({'name': 'B', 'description': 'x', 'default_points': 4}));

    expect(empty.description, isNull);
    expect(empty.points, 3);
    expect(filled.description, 'x');
  });
}
