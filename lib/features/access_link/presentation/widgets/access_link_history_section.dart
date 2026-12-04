import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/presentation/access_link_status_label.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// The previous links of a member, in the order received. Display only.
class AccessLinkHistorySection extends StatelessWidget {
  const AccessLinkHistorySection({
    required this.entries,
    required this.now,
    required this.onRemoveAccess,
    this.removingLinkId,
    super.key,
  });

  final List<AccessLinkHistoryEntry> entries;
  final DateTime now;
  final ValueChanged<AccessLinkHistoryEntry> onRemoveAccess;

  /// The link whose access is being removed; every removal button waits for it.
  final String? removingLinkId;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return KeyedSubtree(
      key: AccessLinkKeys.historySection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTheme.space24),
          Text(S.accessLinkHistoryTitle, style: context.text.titleMedium),
          const SizedBox(height: AppTheme.space8),
          for (final (index, entry) in entries.indexed)
            StaggeredEntrance(
              key: ValueKey(entry.link.id),
              index: index,
              enabled: true,
              child: _buildEntry(context, entry),
            ),
        ],
      ),
    );
  }

  Widget _buildEntry(BuildContext context, AccessLinkHistoryEntry entry) {
    final link = entry.link;
    final status = link.statusAt(now);
    final usedAt = link.usedAt;
    final usedWhatsApp = link.usedWhatsApp;
    // REQ-050: a used link shows the day and the WhatsApp informed. Shown in the phone's local time.
    final title = usedAt == null
        ? S.accessLinkIssuedOn(Fmt.dateTime(link.createdAt.toLocal()))
        : S.accessLinkUsedOn(Fmt.dateTime(usedAt.toLocal()));
    final detail = usedAt == null || usedWhatsApp == null
        ? status.historyLabel
        : S.accessLinkUsedWhatsApp(Fmt.phone(usedWhatsApp));
    final removing = removingLinkId == link.id;

    return Card(
      key: AccessLinkKeys.historyItem(link.id),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon(status), color: _iconColor(context, status)),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.bodyMedium),
                      const SizedBox(height: AppTheme.space4),
                      Text(detail, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            // REQ-050
            if (entry.canRemoveAccess) ...[
              const SizedBox(height: AppTheme.space8),
              TextButton.icon(
                key: AccessLinkKeys.removeAccessButton(link.id),
                onPressed: removingLinkId == null ? () => onRemoveAccess(entry) : null,
                style: TextButton.styleFrom(foregroundColor: context.colors.error),
                icon: const Icon(Icons.person_remove),
                label: AnimatedSwitcher(
                  duration: context.duration((motion) => motion.fast),
                  child: Text(
                    removing ? S.removingAccess : S.removeAccess,
                    key: ValueKey(removing),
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

  IconData _icon(AccessLinkStatus status) => switch (status) {
    AccessLinkStatus.used => Icons.how_to_reg,
    AccessLinkStatus.revoked => Icons.link_off,
    AccessLinkStatus.expired => Icons.schedule,
    AccessLinkStatus.active => Icons.link,
  };

  Color _iconColor(BuildContext context, AccessLinkStatus status) => switch (status) {
    AccessLinkStatus.used || AccessLinkStatus.active => context.colors.primary,
    AccessLinkStatus.revoked || AccessLinkStatus.expired => context.colors.onSurfaceVariant,
  };
}
