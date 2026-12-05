import 'package:flutter/widgets.dart';

/// Keys of the gamification widgets (the You card on the ranking and the approval celebration).
abstract final class GamificationKeys {
  static const Key youCard = Key('gamification-you-card');
  static const Key youCardSkeleton = Key('gamification-you-card-skeleton');
  static const Key youCardPosition = Key('gamification-you-card-position');
  static const Key youCardClimb = Key('gamification-you-card-climb');
  static const Key youCardStanding = Key('gamification-you-card-standing');
  static const Key youCardPassWarning = Key('gamification-you-card-pass-warning');
  static const Key youCardStreak = Key('gamification-you-card-streak');

  /// The band that celebrates the approved attendances ("+10 pontos").
  static const Key approvalCelebration = Key('gamification-approval-celebration');
}
