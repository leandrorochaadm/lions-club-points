import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_choice_hint_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppIconSize, AppIcons, AppSpacing, AppTone, AppToneContext, ThemeContext;

/// What a member answered in the poll for one day, beside their pending attendance. Still, without effect: it is
/// only information for the board and does not count attendance (REQ-065).
// REQ-085
class PollAnswerHint extends StatelessWidget {
  const PollAnswerHint({required this.choice, super.key});

  final PollChoice choice;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (choice) {
      PollChoice.going => (AppIcons.check.regular, AppTone.success),
      PollChoice.notGoing => (AppIcons.close.regular, AppTone.warning),
    };
    final color = context.tone(tone).accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // REQ-085: a plain Icon on purpose. AppIcon animates icon swaps, and this mark must stay still.
        Icon(icon, size: AppIconSize.small.value, color: color),
        const SizedBox(width: AppSpacing.s4),
        Flexible(
          child: Text(choice.hintLabel, style: context.text.bodyMedium?.copyWith(color: color)),
        ),
      ],
    );
  }
}

/// The [PollAnswerHint] of [memberId] for [day] in the poll of [activityId]; nothing when the activity has no poll,
/// the member did not answer for that day, or the poll is loading or failed.
// REQ-085
class PollAnswerHintOf extends ConsumerWidget {
  const PollAnswerHintOf({
    required this.activityId,
    required this.memberId,
    required this.day,
    required this.hintKey,
    super.key,
  });

  final String activityId;
  final String memberId;
  final DateTime day;

  /// Key of the hint itself, which only exists while it is shown.
  final Key hintKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final poll = ref.watch(activityPollProvider(activityId)).value;
    if (poll == null) return const SizedBox.shrink();
    final choice = ref.watch(pollResultProvider(activityId)).value?.choiceOf(memberId: memberId, day: day);
    if (choice == null) return const SizedBox.shrink();
    return PollAnswerHint(key: hintKey, choice: choice);
  }
}
