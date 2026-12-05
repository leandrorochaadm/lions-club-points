import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AnimatedCount,
        AppCard,
        AppIcons,
        AppSpacing,
        Reveal,
        Skeleton,
        SkeletonBox,
        TabularText,
        ThemeContext,
        ValueSwitcher,
        motionDuration;

/// Height of the position line in the skeleton, close to the real headline.
const double _positionSkeletonHeight = 28;

/// Width of the position line in the skeleton.
const double _positionSkeletonWidth = 120;

/// Size of the title line in the skeleton, close to the real title.
const double _titleSkeletonWidth = 80;
const double _titleSkeletonHeight = 14;

/// The You card: the signed-in member's own position in the current year.
///
/// Enters once when it appears; a new position slides in rising when the
/// member climbs and falling when they drop. Below it, the main phrase (points
/// left to climb, tie, lead or ahead by participations), sliding when it
/// changes kind, and how many points are left for the member below to pass,
/// each number counting when its gap changes. Last, the member's meeting
/// streak, counting up when it grows and shrinking away when it drops to 0.
// REQ-076, REQ-081
class RankingYouCard extends ConsumerStatefulWidget {
  const RankingYouCard({required this.neighborhood, super.key});

  final RankingNeighborhood neighborhood;

  @override
  ConsumerState<RankingYouCard> createState() => _RankingYouCardState();
}

class _RankingYouCardState extends ConsumerState<RankingYouCard> {
  AxisDirection _direction = AxisDirection.up;

  @override
  void didUpdateWidget(RankingYouCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.neighborhood.position;
    final now = widget.neighborhood.position;
    // A smaller number is a better place: it comes in rising.
    if (now != before) _direction = now < before ? AxisDirection.up : AxisDirection.down;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = widget.neighborhood.position;
    final label = S.rankingYouPosition(position);
    final neighborhood = widget.neighborhood;
    final pointsToBePassed = neighborhood.pointsToBePassed;
    final standingLabel = _standingLabel(neighborhood);
    // REQ-081: loading, failure and 0 all leave the line out, with no message;
    // a refresh keeps the last streak on screen until the new one arrives.
    final streak = ref.watch(myMeetingStreakProvider).value?.count ?? 0;
    final semanticLabel = [
      S.rankingYouTitle,
      label,
      ?standingLabel,
      if (pointsToBePassed != null) S.pointsToBePassed(pointsToBePassed),
      if (streak > 0) S.meetingStreak(streak),
    ];
    final detailStyle = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Reveal(
      key: GamificationKeys.youCard,
      child: AppCard(
        semanticLabel: semanticLabel.join(' '),
        child: Row(
          children: [
            Icon(AppIcons.ranking.fill, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    S.rankingYouTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  ValueSwitcher(
                    key: GamificationKeys.youCardPosition,
                    valueKey: position,
                    direction: _direction,
                    child: Text(label, style: theme.textTheme.headlineSmall?.tabular),
                  ),
                  // REQ-079: the phrase slides in when it changes kind; the
                  // same kind keeps its place and only its number counts.
                  ValueSwitcher(
                    key: GamificationKeys.youCardStanding,
                    valueKey: neighborhood.standing,
                    child: _standingPhrase(neighborhood, detailStyle),
                  ),
                  // REQ-078: counts from the old gap below to the new one; the
                  // phrase takes the singular or plural of the final value.
                  if (pointsToBePassed != null)
                    KeyedSubtree(
                      key: GamificationKeys.youCardPassWarning,
                      child: AnimatedCount(
                        value: pointsToBePassed,
                        format: (shown) => S.pointsToBePassed(pointsToBePassed, shown: shown.toInt()),
                        style: detailStyle,
                      ),
                    ),
                  _MeetingStreakLine(count: streak, style: detailStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The main phrase as one text, for the screen reader; `null` when there is
  /// no phrase to show.
  // REQ-079
  static String? _standingLabel(RankingNeighborhood neighborhood) {
    final pointsToClimb = neighborhood.pointsToClimb;
    final leadPoints = neighborhood.leadPoints;
    return switch (neighborhood.standing) {
      RankingStanding.climb => pointsToClimb == null ? null : S.pointsToClimb(pointsToClimb),
      RankingStanding.tied => S.youAreTied,
      RankingStanding.lead => leadPoints == null ? null : S.leadPoints(leadPoints),
      RankingStanding.aheadByParticipations => S.aheadByParticipations,
    };
  }

  /// The main phrase of the card; numbers count from the old value to the new
  /// one, and the phrase takes the singular or plural of the final value.
  // REQ-077, REQ-079
  static Widget _standingPhrase(RankingNeighborhood neighborhood, TextStyle? style) {
    final pointsToClimb = neighborhood.pointsToClimb;
    final leadPoints = neighborhood.leadPoints;
    return switch (neighborhood.standing) {
      RankingStanding.climb when pointsToClimb != null => KeyedSubtree(
        key: GamificationKeys.youCardClimb,
        child: AnimatedCount(
          value: pointsToClimb,
          format: (shown) => S.pointsToClimb(pointsToClimb, shown: shown.toInt()),
          style: style,
        ),
      ),
      RankingStanding.lead when leadPoints != null => AnimatedCount(
        value: leadPoints,
        format: (shown) => S.leadPoints(leadPoints, shown: shown.toInt()),
        style: style,
      ),
      RankingStanding.climb || RankingStanding.lead => const SizedBox.shrink(),
      RankingStanding.tied => Text(S.youAreTied, style: style),
      RankingStanding.aheadByParticipations => Text(S.aheadByParticipations, style: style),
    };
  }
}

/// The meeting streak line of the You card: an icon and "X reuniões
/// seguidas". It grows in when the streak appears, counts from the old value
/// to the new one when it changes (the final value at once under reduce
/// motion) and shrinks away with no notice when the streak drops to 0.
// REQ-081
class _MeetingStreakLine extends StatelessWidget {
  const _MeetingStreakLine({required this.count, required this.style});

  final int count;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = count > 0
        ? Padding(
            key: GamificationKeys.youCardStreak,
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: Row(
              children: [
                Icon(AppIcons.fire.fill, color: theme.colorScheme.primary, size: style?.fontSize),
                const SizedBox(width: AppSpacing.s4),
                Flexible(
                  child: AnimatedCount(
                    value: count,
                    format: (shown) => S.meetingStreak(count, shown: shown.toInt()),
                    style: style,
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();
    final duration = motionDuration(context, context.motion.medium);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: context.motion.enter,
      switchOutCurve: context.motion.exitCurve,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: KeyedSubtree(key: ValueKey(count > 0), child: line),
    );
  }
}

/// The You card while the ranking loads: the same shape, no number.
// REQ-076
class RankingYouCardSkeleton extends StatelessWidget {
  const RankingYouCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: GamificationKeys.youCardSkeleton,
      child: AppCard(
        semanticLabel: S.loading,
        child: Skeleton(
          child: Row(
            children: [
              Icon(AppIcons.ranking.regular, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.s16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: _titleSkeletonWidth, height: _titleSkeletonHeight),
                  SizedBox(height: AppSpacing.s8),
                  SkeletonBox(width: _positionSkeletonWidth, height: _positionSkeletonHeight),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
