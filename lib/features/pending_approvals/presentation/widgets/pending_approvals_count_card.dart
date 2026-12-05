import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

const IconData _pendingIcon = Icons.pending_actions; // ui-lint: ignore UI029 no AppIcons in locked tekton_core
const IconData _chevronIcon = Icons.chevron_right; // ui-lint: ignore UI029 no AppIcons in locked tekton_core

/// Home screen shortcut with the number of pending approvals. It stays hidden while loading, on failure and when
/// nothing is pending: the pending approvals page is the one that handles errors.
// REQ-038
class PendingApprovalsCountCard extends ConsumerWidget {
  const PendingApprovalsCountCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingApprovalsProvider);
    // The previous value is kept during a reload, so the card does not blink.
    final value = pending.hasError ? null : pending.value;

    // The size animation makes the content below slide, instead of jumping, when the card shows up or leaves.
    return AnimatedSize(
      duration: context.duration((motion) => motion.fast),
      alignment: Alignment.topCenter,
      child: value == null || value.totalCount == 0
          ? const SizedBox(width: double.infinity)
          : _card(context, S.pendingApprovalsSummary(value.attendanceCount, value.membershipRequestCount)),
    );
  }

  Widget _card(BuildContext context, String text) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.screenPadding, AppTheme.space8, AppTheme.screenPadding, 0),
        child: Semantics(
          button: true,
          label: S.openPendingApprovals,
          // dart format off
          child: Card( // ui-lint: ignore UI028 no AppCard in locked tekton_core
          // dart format on
            key: PendingApprovalsKeys.countCard,
            margin: EdgeInsets.zero,
            color: colors.secondaryContainer,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go(Routes.pendingApprovals),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.space16),
                  child: Row(
                    children: [
                      Icon(_pendingIcon, color: colors.onSecondaryContainer),
                      const SizedBox(width: AppTheme.space12),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: context.duration((motion) => motion.fast),
                          child: SizedBox(
                            key: ValueKey(text),
                            width: double.infinity,
                            child: Text(
                              text,
                              style: theme.textTheme.titleSmall?.copyWith(color: colors.onSecondaryContainer),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      Icon(_chevronIcon, color: colors.onSecondaryContainer),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
