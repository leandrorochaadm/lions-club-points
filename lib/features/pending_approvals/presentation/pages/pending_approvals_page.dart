import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_decision_error_label.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/membership_request_card.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_attendance_group_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

/// The board's pending approvals: the pending attendances by activity and the membership requests of its club.
class PendingApprovalsPage extends ConsumerStatefulWidget {
  const PendingApprovalsPage({super.key});

  @override
  ConsumerState<PendingApprovalsPage> createState() => _PendingApprovalsPageState();
}

class _PendingApprovalsPageState extends ConsumerState<PendingApprovalsPage> {
  // Locks the whole screen, so that two decisions never run at once.
  bool _busy = false;

  // REQ-037: approving or rejecting takes the request out of the pending list.
  Future<void> _decide(MembershipRequest request, {required bool approve}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = approve
          ? await ref.read(approveMembershipRequestProvider)(request)
          : await ref.read(rejectMembershipRequestProvider)(request);
      if (!mounted) return;

      switch (result) {
        case Success(value: null):
          ref.invalidate(pendingApprovalsProvider);
          if (approve) ref.invalidate(clubMembersProvider);
        case Success(value: final error?):
          showDone(context, error.label);
          ref.invalidate(pendingApprovalsProvider);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: S.pendingApprovalsTitle,
      body: AsyncView<PendingApprovals>(
        value: ref.watch(pendingApprovalsProvider),
        onRetry: () => ref.invalidate(pendingApprovalsProvider),
        data: _buildApprovals,
      ),
    );
  }

  // REQ-034: the attendance groups come before the membership requests, both in the order received.
  Widget _buildApprovals(PendingApprovals approvals) {
    if (approvals.isEmpty) return const EmptyView(icon: Icons.task_alt, title: S.noPendingApprovals);

    final groups = approvals.attendanceGroups;
    final requests = approvals.membershipRequests;
    return ListView(
      key: PendingApprovalsKeys.list,
      padding: const EdgeInsets.only(bottom: AppTheme.space16),
      children: [
        if (groups.isNotEmpty) SectionHeader(S.attendancesSection.toUpperCase()),
        for (final (index, group) in groups.indexed)
          StaggeredEntrance(
            key: ValueKey(group.activity.id),
            index: index,
            enabled: true,
            child: PendingAttendanceGroupCard(group: group),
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
