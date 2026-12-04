import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/presentation/activity_poll_error_label.dart';

void main() {
  // REQ-058: dinner of 12/20 with a poll and an empty deadline: poll deadline warning
  test('should warn to give the date and time of the poll deadline', () {
    expect(ActivityPollError.deadlineMissing.label, S.pollDeadlineMissing);
    expect(S.pollDeadlineMissing, 'Informe a data e a hora do prazo da enquete.');
  });
}
