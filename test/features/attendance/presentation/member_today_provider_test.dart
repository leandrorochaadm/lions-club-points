import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../helpers/member_access_fakes.dart';

final _portoVelhoAccess = MemberAccess(
  id: 'a1',
  clubId: 'club-modelo',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: DateTime.utc(2026, 7),
  timeZone: ClubTimeZone.portoVelho,
);

ProviderContainer _container(DateTime now, Result<MemberAccess?> mine) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(now),
      memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()..mineResult = mine),
    ],
  );
  addTearDown(container.dispose);
  container.listen(memberTodayProvider, (_, _) {});
  return container;
}

Future<DateTime> _today(DateTime now, MemberAccess? access) =>
    _container(now, Result.success(access)).read(memberTodayProvider.future);

void main() {
  group('memberTodayProvider', () {
    // REQ-019: at 23h59 of 04/08 on the club clock (Rondônia) it is still 04/08
    test('should be the day before until midnight on the club clock', () async {
      expect(await _today(DateTime.utc(2026, 8, 5, 3, 59), _portoVelhoAccess), DateTime(2026, 8, 4));
    });

    // REQ-019: at 0h00 of 05/08 on the club clock (Rondônia) it is already 05/08
    test('should turn to the new day at 0h00 on the club clock', () async {
      expect(await _today(DateTime.utc(2026, 8, 5, 4), _portoVelhoAccess), DateTime(2026, 8, 5));
    });

    // REQ-019: without a member access the day follows the São Paulo clock
    test('should use the Sao Paulo clock when there is no member access', () async {
      expect(await _today(DateTime.utc(2026, 8, 5, 2, 59), null), DateTime(2026, 8, 4));
      expect(await _today(DateTime.utc(2026, 8, 5, 3), null), DateTime(2026, 8, 5));
    });

    // REQ-019: when the club clock cannot be read there is no club day to offer the attendance
    test('should have no value when the member access fails', () async {
      final container = _container(DateTime.utc(2026, 8, 5, 4), const Result.failure(NetworkFailure()));

      await expectLater(container.read(memberTodayProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(memberTodayProvider).value, isNull);
    });
  });
}
