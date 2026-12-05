import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../helpers/member_access_fakes.dart';
import '../../../helpers/member_poll_fixtures.dart';

Future<ClubTimeZone> _timeZone(MemberAccess? access) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      memberAccessRepositoryProvider.overrideWithValue(
        FakeMemberAccessRepository()..mineResult = Result.success(access),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.listen(memberTimeZoneProvider, (_, _) {});
  return container.read(memberTimeZoneProvider.future);
}

void main() {
  group('memberTimeZoneProvider', () {
    // REQ-052: without a member access the poll deadline follows the São Paulo clock
    test('should fall back to Sao Paulo without member access', () async {
      expect(await _timeZone(null), ClubTimeZone.saoPaulo);
    });

    // REQ-052: the poll deadline follows the clock of the member's club
    test('should use the member club time zone', () async {
      expect(await _timeZone(memberAccessIn(ClubTimeZone.portoVelho)), ClubTimeZone.portoVelho);
    });
  });
}
