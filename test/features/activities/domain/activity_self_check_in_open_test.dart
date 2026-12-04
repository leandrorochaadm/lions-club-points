import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

void main() {
  group('Activity self check-in opening', () {
    final meeting = Activity(
      id: 'a1',
      clubId: 'c1',
      activityTypeId: 't1',
      typeName: 'Reunião',
      name: 'Reunião de 5 de agosto',
      startDate: DateTime(2026, 8, 5),
      endDate: DateTime(2026, 8, 5),
      points: 10,
    );

    // REQ-019: until the activity day comes on the club clock, the member cannot mark the attendance
    test('should open only from the activity day', () {
      expect(meeting.isSelfCheckInOpenOn(DateTime(2026, 8, 5), DateTime(2026, 8, 4)), isFalse);
      expect(meeting.isSelfCheckInOpenOn(DateTime(2026, 8, 5), DateTime(2026, 8, 5)), isTrue);
      expect(meeting.isSelfCheckInOpenOn(DateTime(2026, 8, 5), DateTime(2026, 8, 6)), isTrue);
    });

    // REQ-019: only the day counts, whatever the time of the two dates
    test('should ignore the time of the day and of today', () {
      expect(meeting.isSelfCheckInOpenOn(DateTime(2026, 8, 5, 23, 59), DateTime(2026, 8, 5)), isTrue);
      expect(meeting.isSelfCheckInOpenOn(DateTime(2026, 8, 5), DateTime(2026, 8, 4, 23, 59)), isFalse);
    });
  });
}
