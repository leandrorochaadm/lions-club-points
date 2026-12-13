import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/presentation/access_link_status_label.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppCard,
        AppIcon,
        AppIconRole,
        AppIcons,
        AppSpacing,
        Reveal,
        StaggeredEntrance,
        ThemeContext;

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
          const SizedBox(height: AppSpacing.s24),
          Reveal(
            id: 'access-link-history',
            child: Text(S.accessLinkHistoryTitle, style: context.text.titleMedium),
          ),
          const SizedBox(height: AppSpacing.s8),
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

    return AppCard(
      key: AccessLinkKeys.historyItem(link.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(_icon(status), role: _iconRole(status)),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.bodyMedium),
                    const SizedBox(height: AppSpacing.s4),
                    Text(detail, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          // REQ-050
          if (entry.canRemoveAccess) ...[
            const SizedBox(height: AppSpacing.s8),
            AppButton(
              key: AccessLinkKeys.removeAccessButton(link.id),
              label: removing ? S.removingAccess : S.removeAccess,
              variant: AppButtonVariant.dangerText,
              leadingIcon: AppIcons.userRemove.regular,
              // Block body: a returned future would spin the button while the dialog it opens is up.
              onPressed: removingLinkId == null
                  ? () {
                      onRemoveAccess(entry);
                    }
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  IconData _icon(AccessLinkStatus status) => switch (status) {
    AccessLinkStatus.used => AppIcons.userCheck.regular,
    AccessLinkStatus.revoked => AppIcons.cancelled.regular,
    AccessLinkStatus.expired => AppIcons.clock.regular,
    AccessLinkStatus.active => AppIcons.link.regular,
  };

  AppIconRole _iconRole(AccessLinkStatus status) => switch (status) {
    AccessLinkStatus.used || AccessLinkStatus.active => AppIconRole.accent,
    AccessLinkStatus.revoked || AccessLinkStatus.expired => AppIconRole.secondary,
  };
}
