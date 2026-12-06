import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';
import 'package:lions_club_points/features/activity_poll/presentation/member_poll_status_label.dart';

void main() {
  // REQ-090: each situation of the poll has its own sentence on screen
  test('should label every member poll status', () {
    expect(
      {for (final status in MemberPollStatus.values) status: status.label},
      {
        MemberPollStatus.notAnswered: 'Falta responder a enquete',
        MemberPollStatus.answered: 'Enquete respondida',
        MemberPollStatus.closed: 'Enquete encerrada',
        MemberPollStatus.canceled: 'Cancelado',
      },
    );
  });

  // REQ-090: the sentences come from the strings of the app
  test('should take the labels from the strings', () {
    expect(MemberPollStatus.notAnswered.label, S.pollStatusNotAnswered);
    expect(MemberPollStatus.answered.label, S.pollStatusAnswered);
    expect(MemberPollStatus.closed.label, S.pollStatusClosed);
    expect(MemberPollStatus.canceled.label, S.memberActivityCanceled);
  });
}
