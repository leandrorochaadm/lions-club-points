import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/write_guard.dart';

const _year = LionsYear(2026);

Club _club({DateTime? blockedAt}) => Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Av. Marechal Rondon, 1000',
  presidentName: 'Ana',
  presidentWhatsApp: '69999990000',
  secretaryName: 'Bia',
  secretaryWhatsApp: '69999990001',
  slug: 'modelo-7k2m',
  blockedAt: blockedAt,
);

final _early = DateTime(2027, 6);
final _late = DateTime(2027, 7);

void main() {
  test('active club with no status allows writing', () {
    expect(WriteGuard.check(club: _club()), isNull);
  });

  test('blocked club is refused', () {
    expect(WriteGuard.check(club: _club(blockedAt: _early)), isA<ClubBlocked>());
  });

  test('blocked wins over closed year', () {
    final status = YearStatus(year: _year, closedAt: _early);
    expect(
      WriteGuard.check(
        club: _club(blockedAt: _early),
        status: status,
      ),
      isA<ClubBlocked>(),
    );
  });

  test('closed year is refused with its label', () {
    final failure = WriteGuard.check(
      club: _club(),
      status: YearStatus(year: _year, closedAt: _early),
    );
    expect(failure, isA<YearClosed>());
    expect((failure! as YearClosed).year, '2026-2027');
  });

  test('reopened year allows writing', () {
    final status = YearStatus(year: _year, closedAt: _early, reopenedAt: _late);
    expect(WriteGuard.check(club: _club(), status: status), isNull);
  });

  test('closed again after reopening is refused', () {
    final status = YearStatus(year: _year, closedAt: _late, reopenedAt: _early);
    expect(WriteGuard.check(club: _club(), status: status), isA<YearClosed>());
  });

  test('open year allows writing', () {
    expect(WriteGuard.check(club: _club(), status: YearStatus.open(_year)), isNull);
  });
}
