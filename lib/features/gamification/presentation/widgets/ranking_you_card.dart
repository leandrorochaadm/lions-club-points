import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:tekton_core/tekton_core.dart'
    show AnimatedCount, AppCard, AppIcons, AppSpacing, Reveal, Skeleton, SkeletonBox, TabularText, ValueSwitcher;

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
/// member climbs and falling when they drop. Below it, how many points are
/// left to climb a position and how many are left for the member below to
/// pass, each counting when its gap changes.
// REQ-076
class RankingYouCard extends StatefulWidget {
  const RankingYouCard({required this.neighborhood, super.key});

  final RankingNeighborhood neighborhood;

  @override
  State<RankingYouCard> createState() => _RankingYouCardState();
}

class _RankingYouCardState extends State<RankingYouCard> {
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
    final pointsToClimb = widget.neighborhood.pointsToClimb;
    final pointsToBePassed = widget.neighborhood.pointsToBePassed;
    final semanticLabel = [
      S.rankingYouTitle,
      label,
      if (pointsToClimb != null) S.pointsToClimb(pointsToClimb),
      if (pointsToBePassed != null) S.pointsToBePassed(pointsToBePassed),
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
                  // REQ-077: counts from the old gap to the new one; the
                  // phrase takes the singular or plural of the final value.
                  if (pointsToClimb != null)
                    KeyedSubtree(
                      key: GamificationKeys.youCardClimb,
                      child: AnimatedCount(
                        value: pointsToClimb,
                        format: (shown) => S.pointsToClimb(pointsToClimb, shown: shown.toInt()),
                        style: detailStyle,
                      ),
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
                ],
              ),
            ),
          ],
        ),
      ),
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
