import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';

void main() {
  test('attendancesOfYear returns only the pairs of that Lions year', () async {
    final store = DemoStore.seed(DateTime(2027, 3, 10));
    final repository = DemoAttendanceRepository(store);
    final year = LionsYear.fromDate(DateTime(2027, 3, 10));

    final current = (await repository.attendancesOfYear('club-1', year)).valueOrNull!;
    final other = (await repository.attendancesOfYear('club-1', LionsYear(year.startYear - 5))).valueOrNull!;

    final expected = store.activities
        .where((a) => a.lionsYear == year)
        .fold<int>(
          0,
          (sum, a) => sum + (store.attendance[a.id]?.length ?? 0),
        );
    expect(current, hasLength(expected));
    expect(current, isNotEmpty);
    expect(other, isEmpty);
  });
}
