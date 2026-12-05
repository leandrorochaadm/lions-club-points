import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/data/models/poll_response_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';

Map<String, dynamic> _row({String choice = 'going'}) => {
  'member_id': 'm1',
  'guest_count': 2,
  'choices': {'2026-12-20': choice},
};

PollResponseModel _model({String memberId = 'm1', int guestCount = 2, String choice = 'going'}) =>
    PollResponseModel(memberId: memberId, guestCount: guestCount, choices: {'2026-12-20': choice});

void main() {
  group('PollResponseModel', () {
    // REQ-062: my saved answer of the dinner is "going" with 2 guests
    test('should build the entity from the row', () {
      expect(
        PollResponseModel.fromJson(_row()).toEntity(),
        PollResponse(memberId: 'm1', choices: {DateTime(2026, 12, 20): PollChoice.going}, guestCount: 2),
      );
    });

    // REQ-062: two rows with the same data are the same answer
    test('should compare by value', () {
      expect(_model(), _model());
      expect(_model().hashCode, _model().hashCode);
      expect(_model(memberId: 'm2'), isNot(_model()));
      expect(_model(guestCount: 3), isNot(_model()));
      expect(_model(choice: 'not_going'), isNot(_model()));
    });

    // REQ-062: the only answers are "going" and "not going"
    test('should throw on an unknown choice', () {
      expect(() => PollResponseModel.fromJson(_row(choice: 'maybe')).toEntity(), throwsFormatException);
    });
  });
}
