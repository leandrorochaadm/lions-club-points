import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder.dart';

ApprovalReminder _reminder({String clubId = 'club-a', int attendanceCount = 25, int requestCount = 2}) =>
    ApprovalReminder(clubId: clubId, attendanceCount: attendanceCount, requestCount: requestCount);

void main() {
  group('ApprovalReminder', () {
    // REQ-039: the reminder of a club is a value: its club, attendances and membership requests
    test('should compare by value', () {
      expect(_reminder(), _reminder());
      expect(_reminder().hashCode, _reminder().hashCode);
      expect(_reminder(clubId: 'club-b'), isNot(_reminder()));
      expect(_reminder(attendanceCount: 5), isNot(_reminder()));
      expect(_reminder(requestCount: 0), isNot(_reminder()));
    });
  });
}
