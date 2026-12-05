import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_choice_label.dart';

void main() {
  // REQ-062: the only answers are shown as "Vou" and "Não vou"
  test('should label every poll choice', () {
    expect(
      {for (final choice in PollChoice.values) choice: choice.label},
      {
        PollChoice.going: 'Vou',
        PollChoice.notGoing: 'Não vou',
      },
    );
  });
}
