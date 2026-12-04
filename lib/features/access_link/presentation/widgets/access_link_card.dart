import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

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
  final VoidCallback onCopy;
  final VoidCallback onSend;

  /// `null` when the link can no longer be canceled: no button then.
  final VoidCallback? onRevoke;
  final bool revoking;

  /// Another action of the page is running: canceling waits for it.
  final bool busy;

  @override
  Widget build(BuildContext context) => Card(
    key: AccessLinkKeys.card,
    child: Padding(
      padding: const EdgeInsets.all(AppTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check_circle, color: context.colors.primary),
              const SizedBox(width: AppTheme.space12),
              Expanded(child: Text(S.accessLinkReady, style: context.text.titleMedium)),
            ],
          ),
          const SizedBox(height: AppTheme.space12),
          SelectableText(link, key: AccessLinkKeys.linkText, style: context.text.bodySmall),
          const SizedBox(height: AppTheme.space12),
          Row(
            children: [
              Icon(Icons.schedule, color: context.colors.onSurfaceVariant),
              const SizedBox(width: AppTheme.space8),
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
          const SizedBox(height: AppTheme.space16),
          ElevatedButton.icon(
            key: AccessLinkKeys.sendButton,
            onPressed: onSend,
            icon: const Icon(Icons.send),
            label: const Text(S.sendAccessLink),
          ),
          const SizedBox(height: AppTheme.space8),
          OutlinedButton.icon(
            key: AccessLinkKeys.copyButton,
            onPressed: onCopy,
            icon: const Icon(Icons.copy),
            label: const Text(S.copyShort),
          ),
          // REQ-049
          if (onRevoke != null) ...[
            const SizedBox(height: AppTheme.space8),
            TextButton.icon(
              key: AccessLinkKeys.revokeButton,
              onPressed: revoking || busy ? null : onRevoke,
              style: TextButton.styleFrom(foregroundColor: context.colors.error),
              icon: const Icon(Icons.link_off),
              label: AnimatedSwitcher(
                duration: context.duration((motion) => motion.fast),
                child: Text(
                  revoking ? S.revokingAccessLink : S.revokeAccessLink,
                  key: ValueKey(revoking),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
