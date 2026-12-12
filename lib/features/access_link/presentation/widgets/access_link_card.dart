import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppCard, AppIcons, AppSpacing, SuccessCheck, ThemeContext;

/// The issued link in sight, with the two ways of handing it to the member.
class AccessLinkCard extends StatelessWidget {
  const AccessLinkCard({
    required this.link,
    required this.expiresAt,
    required this.onCopy,
    required this.onSend,
    this.onRevoke,
    this.revoking = false,
    this.busy = false,
    super.key,
  });

  final String link;
  final DateTime expiresAt;
  final Future<void> Function() onCopy;
  final Future<void> Function() onSend;

  /// `null` when the link can no longer be canceled: no button then.
  final Future<void> Function()? onRevoke;
  final bool revoking;

  /// Another action of the page is running: canceling waits for it.
  final bool busy;

  @override
  Widget build(BuildContext context) => AppCard(
    key: AccessLinkKeys.card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SuccessCheck(size: AppSpacing.s32, color: context.colors.primary),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: Text(S.accessLinkReady, style: context.text.titleMedium)),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        SelectableText(link, key: AccessLinkKeys.linkText, style: context.text.bodySmall),
        const SizedBox(height: AppSpacing.s12),
        Row(
          children: [
            Icon(AppIcons.clock.regular, color: context.colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                // REQ-048: shown in the phone's local time.
                S.accessLinkValidUntil(Fmt.dateTime(expiresAt.toLocal())),
                key: AccessLinkKeys.validUntil,
                style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        AppButton(
          key: AccessLinkKeys.sendButton,
          label: S.sendAccessLink,
          leadingIcon: AppIcons.send.regular,
          expand: true,
          onPressed: onSend,
        ),
        const SizedBox(height: AppSpacing.s8),
        AppButton(
          key: AccessLinkKeys.copyButton,
          label: S.copyShort,
          variant: AppButtonVariant.outline,
          leadingIcon: AppIcons.copy.regular,
          expand: true,
          onPressed: onCopy,
        ),
        // REQ-049
        if (onRevoke != null) ...[
          const SizedBox(height: AppSpacing.s8),
          AppButton(
            key: AccessLinkKeys.revokeButton,
            label: revoking ? S.revokingAccessLink : S.revokeAccessLink,
            variant: AppButtonVariant.dangerText,
            leadingIcon: AppIcons.cancelled.regular,
            onPressed: revoking || busy ? null : onRevoke,
          ),
        ],
      ],
    ),
  );
}
