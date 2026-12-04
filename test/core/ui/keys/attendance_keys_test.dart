import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';

void main() {
  group('MemberActivitiesKeys', () {
    // REQ-022: the key of the 05/08 button and status is the same with or without the time
    test('should build the same key for the same day', () {
      final date = DateTime(2026, 8, 5);
      final dateAndTime = DateTime(2026, 8, 5, 10);

      expect(MemberActivitiesKeys.markButton('a1', date), MemberActivitiesKeys.markButton('a1', dateAndTime));
      expect(MemberActivitiesKeys.status('a1', date), MemberActivitiesKeys.status('a1', dateAndTime));
      expect(MemberActivitiesKeys.markButton('a1', date), const Key('member-activities-mark-a1-2026-08-05'));
      expect(MemberActivitiesKeys.status('a1', date), const Key('member-activities-status-a1-2026-08-05'));
    });

    // REQ-022: each activity and day has its own key
    test('should build different keys for another day or activity', () {
      final date = DateTime(2026, 8, 5);

      expect(
        MemberActivitiesKeys.markButton('a1', date),
        isNot(MemberActivitiesKeys.markButton('a1', DateTime(2026, 8, 6))),
      );
      expect(MemberActivitiesKeys.markButton('a1', date), isNot(MemberActivitiesKeys.markButton('a2', date)));
      expect(MemberActivitiesKeys.status('a1', date), isNot(MemberActivitiesKeys.status('a1', DateTime(2026, 8, 6))));
      expect(MemberActivitiesKeys.status('a1', date), isNot(MemberActivitiesKeys.status('a2', date)));
    });
  });
}
