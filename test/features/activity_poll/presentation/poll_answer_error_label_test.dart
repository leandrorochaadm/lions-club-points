import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_answer_error_label.dart';

void main() {
  // REQ-062: sending without the choice warns "Escolha se você vai."
  test('should ask the member to choose', () {
    expect(PollAnswerError.choiceMissing.label, 'Escolha se você vai.');
  });

  // REQ-062: going without the number warns how many people the member takes along
  test('should ask how many people the member takes along', () {
    expect(PollAnswerError.guestCountMissing.label, 'Informe quantas pessoas você leva. Se for sozinho, deixe 0.');
  });

  test('should explain that the poll was not found', () {
    expect(PollAnswerError.pollNotFound.label, 'Enquete não encontrada.');
  });

  // REQ-063: answering after the deadline shows "Enquete encerrada."
  test('should label the closed poll', () {
    expect(PollAnswerError.pollClosed.label, 'Enquete encerrada.');
  });

  // REQ-066: answering a canceled activity shows "Este evento foi cancelado."
  test('should label the canceled activity', () {
    expect(PollAnswerError.activityCanceled.label, 'Este evento foi cancelado.');
  });
}
