import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

Activity _activity(DateTime startDate, DateTime endDate) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't-ca',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: startDate,
  endDate: endDate,
  points: 10,
);

void main() {
  final campaign = _activity(DateTime(2026, 12, 20), DateTime(2026, 12, 22));

  // REQ-056: a range from 20/12 to 22/12 against an activity on 22/12 touches the last day
  test('should share a day when ranges touch on the last day', () {
    expect(campaign.sharesDayWith(DateTime(2026, 12, 22), DateTime(2026, 12, 22)), isTrue);
  });

  // REQ-056: a range from 20/12 to 22/12 against an activity on 23/12 shares no day
  test('should not share a day when the other starts the day after', () {
    expect(campaign.sharesDayWith(DateTime(2026, 12, 23), DateTime(2026, 12, 23)), isFalse);
  });

  // REQ-056: a one-day activity on 05/08 at 23h and a range on 05/08 at 0h share the day
  test('should compare days ignoring time of day', () {
    final meeting = _activity(DateTime(2026, 8, 5, 23), DateTime(2026, 8, 5, 23));

    expect(meeting.sharesDayWith(DateTime(2026, 8, 5), DateTime(2026, 8, 5)), isTrue);
  });

  test('should share a day when ranges touch on the first day', () {
    expect(campaign.sharesDayWith(DateTime(2026, 12, 18), DateTime(2026, 12, 20)), isTrue);
  });

  test('should not share a day when the other ends the day before', () {
    expect(campaign.sharesDayWith(DateTime(2026, 12, 18), DateTime(2026, 12, 19)), isFalse);
  });

  test('should not share a day with an invalid range', () {
    expect(campaign.sharesDayWith(DateTime(2026, 12, 22), DateTime(2026, 12, 20)), isFalse);
  });
}
