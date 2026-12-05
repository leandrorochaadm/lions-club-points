import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/presentation/weekday_label.dart';

void main() {
  // REQ-091: every weekday, from Monday 15/12/2025 to Sunday 21/12/2025
  test('should name every weekday', () {
    final names = [for (var day = 15; day <= 21; day++) weekdayLabel(DateTime(2025, 12, day))];

    expect(names, ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo']);
  });
}
