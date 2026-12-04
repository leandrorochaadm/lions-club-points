import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/usecases/get_pending_approvals.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pending_approvals_providers.g.dart';

@riverpod
GetPendingApprovals getPendingApprovals(Ref ref) => GetPendingApprovals(
  ref.watch(attendanceApprovalRepositoryProvider),
  ref.watch(membershipDecisionRepositoryProvider),
);

// REQ-034
@riverpod
Future<PendingApprovals> pendingApprovals(Ref ref) => ref.watch(getPendingApprovalsProvider)().unwrap();
