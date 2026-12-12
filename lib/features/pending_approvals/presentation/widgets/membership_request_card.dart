import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/decision_not_done.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, AppCard, AppSpacing;

/// One pending membership request, with the board's two decisions.
class MembershipRequestCard extends StatelessWidget {
  const MembershipRequestCard({
    required this.request,
    required this.enabled,
    required this.onApprove,
    required this.onReject,
    super.key,
  });

  final MembershipRequest request;
  final bool enabled;

  /// Each decision fails with [DecisionNotDone] when it does not go through.
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubName = request.clubName;
    // REQ-037: the board sees name, Club and WhatsApp, and approves or rejects.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
      child: AppCard(
        key: PendingApprovalsKeys.request(request.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s8,
          children: [
            Text(request.fullName, style: theme.textTheme.titleMedium),
            if (clubName != null) Text(clubName, style: theme.textTheme.bodyMedium),
            Text(S.whatsAppOf(Fmt.phone(request.whatsApp)), style: theme.textTheme.bodyMedium),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: AppSpacing.s8,
              overflowSpacing: AppSpacing.s8,
              children: [
                AppButton(
                  key: PendingApprovalsKeys.reject(request.id),
                  label: S.reject,
                  variant: AppButtonVariant.outline,
                  onError: reportDecisionError,
                  onPressed: enabled ? onReject : null,
                ),
                AppButton(
                  key: PendingApprovalsKeys.approve(request.id),
                  label: S.approve,
                  showSuccess: true,
                  onError: reportDecisionError,
                  onPressed: enabled ? onApprove : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
