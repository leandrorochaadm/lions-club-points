import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

void main() {
  group('Activity self check-in deadline', () {
    Activity activityOf(DateTime startDate, [DateTime? endDate]) => Activity(
      id: 'a1',
      clubId: 'c1',
      activityTypeId: 't1',
      typeName: 'Reunião',
      name: 'Reunião de 5 de agosto',
      startDate: startDate,
      endDate: endDate ?? startDate,
      points: 10,
    );

    final meeting = activityOf(DateTime(2026, 8, 5));

    // REQ-020: meeting of 08/05, João may mark until 23h59 of 09/04
    test('should keep the deadline open until the end of the 30th day', () {
      expect(Activity.selfCheckInWindowDays, 30);
      expect(meeting.isSelfCheckInDeadlinePassedOn(DateTime(2026, 9, 3)), isFalse);
      expect(meeting.isSelfCheckInDeadlinePassedOn(DateTime(2026, 9, 4, 23, 59)), isFalse);
    });

    // REQ-020: meeting of 08/05, on 09/05 (31 days later) the deadline has passed
    test('should close the deadline on the 31st day', () {
      expect(meeting.isSelfCheckInDeadlinePassedOn(DateTime(2026, 9, 5)), isTrue);
      expect(meeting.isSelfCheckInDeadlinePassedOn(DateTime(2026, 10, 20)), isTrue);
    });

    // REQ-020: the deadline of an activity from 12/20 to 12/22 counts from its end date
    test('should count the deadline from the end date', () {
      final campaign = activityOf(DateTime(2026, 12, 20), DateTime(2026, 12, 22));

      expect(campaign.selfCheckInDeadline, DateTime(2027, 1, 21));
      expect(campaign.isSelfCheckInDeadlinePassedOn(DateTime(2027, 1, 21)), isFalse);
      expect(campaign.isSelfCheckInDeadlinePassedOn(DateTime(2027, 1, 22)), isTrue);
    });

    // REQ-020: the deadline is a day without time, across months and years
    test('should build the deadline from calendar fields', () {
      expect(meeting.selfCheckInDeadline, DateTime(2026, 9, 4));
      expect(activityOf(DateTime(2026, 12, 22)).selfCheckInDeadline, DateTime(2027, 1, 21));
    });
  });
}
