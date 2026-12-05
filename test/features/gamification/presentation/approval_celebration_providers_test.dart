import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/data/device/seen_approval_store.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/check_approval_celebration.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/approval_celebration_providers.dart';

import '../../../helpers/member_attendance_fakes.dart';
import '../../../helpers/seen_approval_fakes.dart';

void main() {
  group('approval celebration providers', () {
    // REQ-080: the seen attendances live on the device for the whole session
    test('should keep one device store for the whole session', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final first = container.read(seenApprovalRepositoryProvider);
      final second = container.read(seenApprovalRepositoryProvider);

      expect(first, isA<SeenApprovalStore>());
      expect(identical(first, second), isTrue);
    });

    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos"
    test('should check the celebration with the attendances and the seen attendances of the device', () async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [celebrationAttendance('a1', points: 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});
      final container = ProviderContainer(
        overrides: [
          memberAttendanceRepositoryProvider.overrideWithValue(attendances),
          seenApprovalRepositoryProvider.overrideWithValue(seen),
        ],
      );
      addTearDown(container.dispose);

      final check = container.read(checkApprovalCelebrationProvider);
      final result = await check('joao');

      expect(check, isA<CheckApprovalCelebration>());
      expect(result.valueOrNull, 10);
      expect(seen.seenOf('joao'), {'a1'});
    });
  });
}
