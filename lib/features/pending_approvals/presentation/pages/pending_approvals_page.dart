import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/approval_reminder_opt_in_card.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/iphone_install_guide_card.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_approval_error_label.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_decision_error_label.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/membership_request_card.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_approvals_count_card.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_attendance_group_card.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/queue_cleared_celebration.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing, StaggeredEntrance, ThemeContext;

/// Height kept for the list, however tall the cards above it are.
const double _minListHeight = LionsSizes.listRowHeight * 2;

/// The board's pending approvals: the pending attendances by activity and the membership requests of its club.
/// It is where the board lands (REQ-001), so the cards of the board sit on top of the list.
class PendingApprovalsPage extends ConsumerStatefulWidget {
  const PendingApprovalsPage({super.key});

  @override
  ConsumerState<PendingApprovalsPage> createState() => _PendingApprovalsPageState();
}

class _PendingApprovalsPageState extends ConsumerState<PendingApprovalsPage> {
  // Locks the whole screen, so that two decisions never run at once.
  bool _busy = false;

  // The attendance button whose decision is being sent.
  Key? _actingKey;

  // A decision on this screen emptied the list: "Tudo em dia!" takes the place of the empty message.
  // REQ-084
  bool _cleared = false;

  // REQ-035
  Future<void> _approveAttendance(PendingAttendance item) => _decideAttendance(
    PendingApprovalsKeys.attendanceApprove(item.attendance.id),
    () => ref.read(approveAttendanceProvider)(item.attendance),
  );

  // REQ-035
  Future<void> _approveAll(PendingAttendanceGroup group) =>
      _decideAttendance(PendingApprovalsKeys.approveAll(group.activity.id), () async {
        final result = await ref.read(approveActivityAttendancesProvider)(group.activity.id);
        return switch (result) {
          Success() => const Result<AttendanceApprovalError?>.success(null),
          Failed(:final failure) => Result<AttendanceApprovalError?>.failure(failure),
        };
      });

  // REQ-036
  Future<void> _rejectAttendance(PendingAttendance item) => _decideAttendance(
    PendingApprovalsKeys.attendanceReject(item.attendance.id),
    () => ref.read(rejectAttendanceProvider)(item.attendance),
  );

  // REQ-035, REQ-036: a decided attendance leaves the pending list; only an approved one counts in the ranking.
  Future<void> _decideAttendance(Key actingKey, Future<Result<AttendanceApprovalError?>> Function() send) async {
    if (_busy) return;
    unawaited(HapticFeedback.lightImpact());
    setState(() {
      _busy = true;
      _actingKey = actingKey;
    });
    final before = ref.read(pendingApprovalsProvider).value;
    try {
      final result = await send();
      if (!mounted) return;

      switch (result) {
        case Success(value: null):
          ref.invalidate(clubRankingProvider);
          await _reloadAfterDecision(before);
        case Success(value: final error?):
          showProblem(context, error.label);
          ref.invalidate(pendingApprovalsProvider);
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _actingKey = null;
        });
      }
    }
  }

  // REQ-037: approving or rejecting takes the request out of the pending list.
  Future<void> _decide(MembershipRequest request, {required bool approve}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final before = ref.read(pendingApprovalsProvider).value;
    try {
      final result = approve
          ? await ref.read(approveMembershipRequestProvider)(request)
          : await ref.read(rejectMembershipRequestProvider)(request);
      if (!mounted) return;

      switch (result) {
        case Success(value: null):
          if (approve) ref.invalidate(clubMembersProvider);
          await _reloadAfterDecision(before);
        case Success(value: final error?):
          showProblem(context, error.label);
          ref.invalidate(pendingApprovalsProvider);
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Reads the list again after a decision of this person and celebrates when it was the last pending approval.
  // REQ-084
  Future<void> _reloadAfterDecision(PendingApprovals? before) async {
    final PendingApprovals after;
    try {
      after = await ref.refresh(pendingApprovalsProvider.future);
    } on Failure {
      // The list shows its own error, with "try again".
      return;
    }
    if (!mounted || before == null || !after.isClearedBy(before: before)) return;
    setState(() => _cleared = true);
  }

  @override
  Widget build(BuildContext context) {
    // REQ-084: pending approvals coming back end the celebration; emptying again without a decision is not celebrated.
    ref.listen(pendingApprovalsProvider, (_, next) {
      if (_cleared && next.value?.isEmpty == false) setState(() => _cleared = false);
    });
    return AppScaffold(
      title: S.pendingApprovalsTitle,
      // REQ-105: a tab of the board bar has no back arrow.
      showBack: false,
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            // The cards scroll on their own when the screen is short, so the list keeps some room.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: math.max(0, constraints.maxHeight - _minListHeight)),
              child: const SingleChildScrollView(
                primary: false,
                child: Column(
                  children: [
                    // REQ-040: never instead of the count.
                    IphoneInstallGuideCard(),
                    // REQ-039: only on a phone that can receive it.
                    ApprovalReminderOptInCard(),
                    // REQ-038, REQ-083: the number and who is waiting.
                    PendingApprovalsCountCard(),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AsyncView<PendingApprovals>(
                value: ref.watch(pendingApprovalsProvider),
                onRetry: () => ref.invalidate(pendingApprovalsProvider),
                data: _buildApprovals,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // REQ-034: the attendance groups come before the membership requests, both in the order received.
  Widget _buildApprovals(PendingApprovals approvals) => AnimatedSwitcher(
    // The empty message, or "Tudo em dia!" after the last decision here, fades in.
    duration: context.duration((motion) => motion.medium),
    child: switch (approvals.isEmpty) {
      true when _cleared => const QueueClearedCelebration(),
      true => const EmptyView(icon: Icons.task_alt, title: S.noPendingApprovals),
      false => _buildList(approvals),
    },
  );

  Widget _buildList(PendingApprovals approvals) {
    final groups = approvals.attendanceGroups;
    final requests = approvals.membershipRequests;
    final groupCards = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, group) in groups.indexed)
          StaggeredEntrance(
            key: ValueKey(group.activity.id),
            index: index,
            enabled: true,
            child: PendingAttendanceGroupCard(
              group: group,
              enabled: !_busy,
              actingKey: _actingKey,
              onApprove: _approveAttendance,
              onReject: _rejectAttendance,
              onApproveAll: () => _approveAll(group),
            ),
          ),
      ],
    );
    return ListView(
      key: PendingApprovalsKeys.list,
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      children: [
        if (groups.isNotEmpty) SectionHeader(S.attendancesSection.toUpperCase()),
        // The list closes the gap smoothly when a decided group leaves it. AnimatedSize takes no zero duration.
        if (context.reduceMotion)
          groupCards
        else
          AnimatedSize(
            duration: context.motion.medium,
            curve: context.motion.standard,
            alignment: Alignment.topCenter,
            child: groupCards,
          ),
        if (requests.isNotEmpty) SectionHeader(S.membershipRequestsSection.toUpperCase()),
        for (final (index, request) in requests.indexed)
          StaggeredEntrance(
            // Keeps each card's state with its request when one leaves the list.
            key: ValueKey(request.id),
            // The entrance continues from the last attendance group.
            index: groups.length + index,
            enabled: true,
            child: MembershipRequestCard(
              request: request,
              enabled: !_busy,
              onApprove: () => _decide(request, approve: true),
              onReject: () => _decide(request, approve: false),
            ),
          ),
      ],
    );
  }
}
