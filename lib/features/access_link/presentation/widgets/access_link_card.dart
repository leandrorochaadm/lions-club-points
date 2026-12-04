import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// The issued link in sight, with the two ways of handing it to the member.
class AccessLinkCard extends StatelessWidget {
  const AccessLinkCard({required this.link, required this.onCopy, required this.onSend, super.key});

  final String link;
  final VoidCallback onCopy;
  final VoidCallback onSend;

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
        ],
      ),
    ),
  );
}
