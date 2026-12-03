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
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/membership_request_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

/// The board's pending approvals: for now, the membership requests of its club.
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
          ref.invalidate(pendingMembershipRequestsProvider);
          if (approve) ref.invalidate(clubMembersProvider);
        case Success(value: final error?):
          showDone(context, error.label);
          ref.invalidate(pendingMembershipRequestsProvider);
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
      body: AsyncView<List<MembershipRequest>>(
        value: ref.watch(pendingMembershipRequestsProvider),
        onRetry: () => ref.invalidate(pendingMembershipRequestsProvider),
        data: _buildRequests,
      ),
    );
  }

  // REQ-037: the requests keep the order received, oldest first.
  Widget _buildRequests(List<MembershipRequest> requests) {
    if (requests.isEmpty) return const EmptyView(icon: Icons.task_alt, title: S.noPendingApprovals);

    return ListView(
      key: PendingApprovalsKeys.list,
      padding: const EdgeInsets.only(bottom: AppTheme.space16),
      children: [
        SectionHeader(S.membershipRequestsSection.toUpperCase()),
        for (final (index, request) in requests.indexed)
          StaggeredEntrance(
            // Keeps each card's state with its request when one leaves the list.
            key: ValueKey(request.id),
            index: index,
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
