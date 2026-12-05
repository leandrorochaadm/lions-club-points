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

  /// The notice "Sua presença espera a aprovação há N dias" next to the attendance [attendanceId].
  static Key pendingWait(String attendanceId) => Key('gamification-pending-wait-$attendanceId');

  /// The button "Falar com a Diretoria" next to the attendance [attendanceId].
  static Key talkToBoard(String attendanceId) => Key('gamification-talk-to-board-$attendanceId');

  /// The option of the board person [memberId] in the sheet of "Falar com a Diretoria".
  static Key boardContactOption(String memberId) => Key('gamification-board-contact-option-$memberId');
}
