import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

void main() {
  test('day keeps the calendar fields without converting the time zone', () {
    expect(PbDate.day(DateTime(2026, 8, 5, 22)), '2026-08-05 00:00:00.000Z');
    expect(PbDate.day(DateTime(2026, 1, 9)), '2026-01-09 00:00:00.000Z');
  });

  test('instant formats UTC with milliseconds', () {
    expect(PbDate.instant(DateTime.utc(2026, 10, 21, 12, 30, 5, 123, 456)), '2026-10-21 12:30:05.123Z');
    final local = DateTime(2026, 10, 21, 9, 30, 5, 7);
    expect(PbDate.instant(local), PbDate.instant(local.toUtc()));
    expect(PbDate.instant(local), endsWith('.007Z'));
  });

  test('parseDay reads the first 10 characters as a local day', () {
    final day = PbDate.parseDay('2026-06-30 00:00:00.000Z');
    expect(day, DateTime(2026, 6, 30));
    expect(day.isUtc, isFalse);
    expect(LionsYear.fromDate(day).startYear, 2025);
  });

  test('parseInstant returns null for empty values', () {
    expect(PbDate.parseInstant(''), isNull);
    expect(PbDate.parseInstant(null), isNull);
    expect(PbDate.parseInstant('2026-09-01 10:00:00.000Z'), DateTime.utc(2026, 9, 1, 10));
  });
}
