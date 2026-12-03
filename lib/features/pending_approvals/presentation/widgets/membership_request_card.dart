import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';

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
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubName = request.clubName;
    // REQ-037: the board sees name, Club and WhatsApp, and approves or rejects.
    return Card(
      key: PendingApprovalsKeys.request(request.id),
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.space8,
          children: [
            Text(request.fullName, style: theme.textTheme.titleMedium),
            if (clubName != null) Text(clubName, style: theme.textTheme.bodyMedium),
            Text(S.whatsAppOf(Fmt.phone(request.whatsApp)), style: theme.textTheme.bodyMedium),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: AppTheme.space8,
              overflowSpacing: AppTheme.space8,
              children: [
                TextButton(
                  key: PendingApprovalsKeys.reject(request.id),
                  onPressed: enabled ? onReject : null,
                  child: const Text(S.reject),
                ),
                FilledButton(
                  key: PendingApprovalsKeys.approve(request.id),
                  onPressed: enabled ? onApprove : null,
                  child: const Text(S.approve),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
