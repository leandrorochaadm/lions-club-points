import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/data/models/activity_poll_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';

ActivityPollModel _model({String id = 'p1', String activityId = 'a1', DateTime? deadline}) =>
    ActivityPollModel(id: id, activityId: activityId, deadline: deadline ?? DateTime.utc(2026, 12, 19, 22));

void main() {
  // REQ-058: the stored row is read with the deadline as a UTC instant
  test('should read the activity_poll row', () {
    final model = ActivityPollModel.fromJson(const {
      'id': 'p1',
      'activity_id': 'a1',
      'deadline': '2026-12-19T22:00:00+00:00',
    });

    expect(model, _model());
    expect(model.toEntity(), ActivityPoll(id: 'p1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22)));
  });

  // REQ-058: models with the same fields are equal
  test('should compare by value', () {
    expect(_model(), _model());
    expect(_model().hashCode, _model().hashCode);
    expect(_model(), isNot(_model(id: 'p2')));
    expect(_model(), isNot(_model(activityId: 'a2')));
    expect(_model(), isNot(_model(deadline: DateTime.utc(2026, 12, 21, 14))));
  });
}
