import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AnimatedCount, ExpandReveal, StaggeredEntrance, ThemeContext;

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

    final child = value == null || value.totalCount == 0
        ? const SizedBox(width: double.infinity)
        : _card(context, value);
    // With reduce motion the size just jumps: an AnimatedSize with zero duration fails when the card height
    // changes (the waiting members phrases come and go).
    if (context.reduceMotion) return child;
    // The size animation makes the content below slide, instead of jumping, when the card shows up or leaves.
    return AnimatedSize(duration: context.motion.fast, alignment: Alignment.topCenter, child: child);
  }

  Widget _card(BuildContext context, PendingApprovals value) {
    final text = S.pendingApprovalsSummary(value.attendanceCount, value.membershipRequestCount);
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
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
                            _WaitingMembers(pending: value),
                          ],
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

/// "X associados esperam para ver os pontos" and "A mais antiga espera há N dias", below the number of pending
/// approvals. Both phrases grow in and shrink away together; the last values stay on screen while they shrink.
// REQ-083
class _WaitingMembers extends ConsumerStatefulWidget {
  const _WaitingMembers({required this.pending});

  final PendingApprovals pending;

  @override
  ConsumerState<_WaitingMembers> createState() => _WaitingMembersState();
}

class _WaitingMembersState extends ConsumerState<_WaitingMembers> {
  /// Last phrases shown, kept so the reveal has something to shrink when the last attendance leaves.
  int _members = 0;
  int? _days;

  @override
  Widget build(BuildContext context) {
    // REQ-083: the days are counted on the club clock; without the club the days phrase stays out.
    final timeZone = ref.watch(currentClubProvider).value?.timeZone;
    final now = ref.watch(nowProvider);
    final members = widget.pending.waitingMemberCount;
    final waiting = members > 0;
    if (waiting) {
      _members = members;
      _days = timeZone == null ? null : widget.pending.oldestWaitDays(now: now, timeZone: timeZone);
    }

    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer);
    final days = _days;
    final shownMembers = _members;

    return ExpandReveal(
      expanded: waiting,
      child: Padding(
        padding: const EdgeInsets.only(top: AppTheme.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KeyedSubtree(
              key: PendingApprovalsKeys.waitingMembers,
              child: AnimatedCount(
                value: shownMembers,
                format: (shown) => S.waitingMembers(shownMembers, shown: shown.toInt()),
                style: style,
              ),
            ),
            if (days != null)
              Text(
                days == 0 ? S.oldestWaitToday : S.oldestWait(days),
                key: PendingApprovalsKeys.oldestWait,
                style: style,
              ),
          ],
        ),
      ),
    );
  }
}
