import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_choice_hint_label.dart';

void main() {
  group('PollChoiceHintLabel', () {
    // REQ-085: "Vou" reads "Disse que ia"
    test('should read Disse que ia for going', () {
      expect(S.saidGoing, 'Disse que ia');
      expect(PollChoice.going.hintLabel, S.saidGoing);
    });

    // REQ-085: "Não vou" reads "Disse que não ia"
    test('should read Disse que não ia for not going', () {
      expect(S.saidNotGoing, 'Disse que não ia');
      expect(PollChoice.notGoing.hintLabel, S.saidNotGoing);
    });
  });
}
