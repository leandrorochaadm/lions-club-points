import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/data/device/seen_approval_store.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/check_approval_celebration.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'approval_celebration_providers.g.dart';

/// The approved attendances seen on this device; overridden in tests.
// REQ-080
@Riverpod(keepAlive: true)
SeenApprovalRepository seenApprovalRepository(Ref ref) => SeenApprovalStore();

// REQ-080
@riverpod
CheckApprovalCelebration checkApprovalCelebration(Ref ref) =>
    CheckApprovalCelebration(ref.watch(memberAttendanceRepositoryProvider), ref.watch(seenApprovalRepositoryProvider));
