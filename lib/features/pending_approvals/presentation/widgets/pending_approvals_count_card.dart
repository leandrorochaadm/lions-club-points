import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AnimatedCount,
        AppCard,
        AppIcon,
        AppIconRole,
        AppIcons,
        AppSizes,
        AppSpacing,
        ExpandReveal,
        LivePulse,
        StaggeredEntrance,
        ThemeContext,
        ValueSwitcher;

/// Card with the number of pending approvals, on top of the pending approvals page. It stays hidden while loading,
/// on failure and when nothing is pending: the list below is the one that handles errors.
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
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
        child: AppCard(
          key: PendingApprovalsKeys.countCard,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Row(
              children: [
                AppIcon(AppIcons.pending.regular, role: AppIconRole.accent),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueSwitcher(
                        valueKey: text,
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: colors.onSurface)),
                        ),
                      ),
                      _WaitingMembers(pending: value),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                // The card only shows with something pending, so the dot always means "someone is waiting".
                const LivePulse(),
              ],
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
    final style = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final days = _days;
    final shownMembers = _members;

    return ExpandReveal(
      expanded: waiting,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s4),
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
