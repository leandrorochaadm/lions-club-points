import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

void main() {
  test('anos distintos do mais novo ao mais antigo', () {
    final years = LionsYear.distinctDescending([2025, 2026, 2025, 2024]);
    expect(years.map((year) => year.label), ['2026-2027', '2025-2026', '2024-2025']);
  });

  test('sem anos devolve lista vazia', () {
    expect(LionsYear.distinctDescending(const []), isEmpty);
  });
}
