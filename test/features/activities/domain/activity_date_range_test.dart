import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

Activity _activity({DateTime? startDate, DateTime? endDate, DateTime? date}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: startDate,
  endDate: endDate,
  date: date,
  points: 10,
);

void main() {
  group('Activity date range', () {
    // REQ-051: a campaign from 20/12 to 22/12 has 3 activity days.
    test('should have 3 days when campaign runs from 20/12 to 22/12', () {
      final activity = _activity(startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22));

      expect(activity.days, [DateTime(2026, 12, 20), DateTime(2026, 12, 21), DateTime(2026, 12, 22)]);
      expect(Activity.isValidDateRange(activity.startDate, activity.endDate), isTrue);
      expect(() => activity.days.add(DateTime(2026, 12, 23)), throwsUnsupportedError);
    });

    // REQ-051: a meeting with start and end on 05/08 has 1 activity day.
    test('should have 1 day when start and end are 05/08', () {
      final activity = _activity(startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5));

      expect(activity.days, [DateTime(2026, 8, 5)]);
      expect(Activity.isValidDateRange(activity.startDate, activity.endDate), isTrue);
    });

    // REQ-051: start on 22/12 and end on 20/12 is rejected, so no activity can be saved.
    test('should reject range when end date is before start date', () {
      final activity = _activity(startDate: DateTime(2026, 12, 22), endDate: DateTime(2026, 12, 20));

      expect(Activity.isValidDateRange(activity.startDate, activity.endDate), isFalse);
      expect(activity.days, isEmpty);
    });

    // REQ-051: an end date one day after the start date is accepted and gives 2 days.
    test('should accept range when end date is one day after start date', () {
      final activity = _activity(startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 6));

      expect(Activity.isValidDateRange(activity.startDate, activity.endDate), isTrue);
      expect(activity.days, [DateTime(2026, 8, 5), DateTime(2026, 8, 6)]);
    });

    // REQ-051: the time of day is ignored when start is 20/12 at 23:00 and end is 20/12 at 08:00.
    test('should ignore time of day when comparing and listing days', () {
      final activity = _activity(startDate: DateTime(2026, 12, 20, 23), endDate: DateTime(2026, 12, 20, 8));

      expect(Activity.isValidDateRange(activity.startDate, activity.endDate), isTrue);
      expect(activity.days, [DateTime(2026, 12, 20)]);
    });

    // REQ-051: an activity from 30/12/2026 to 02/01/2027 lists 4 days across the year boundary.
    test('should list days across month and year boundary', () {
      final activity = _activity(startDate: DateTime(2026, 12, 30), endDate: DateTime(2027, 1, 2));

      expect(activity.days, [
        DateTime(2026, 12, 30),
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 1),
        DateTime(2027, 1, 2),
      ]);
    });

    // REQ-051: without an end date, an activity starting on 05/08 also ends on 05/08.
    test('should default end date to start date when end date is missing', () {
      final activity = _activity(startDate: DateTime(2026, 8, 5));

      expect(activity.endDate, DateTime(2026, 8, 5));
      expect(activity.days, [DateTime(2026, 8, 5)]);
    });

    // REQ-051: the legacy date 05/08 becomes both the start date and the end date.
    test('should map legacy date to start and end date', () {
      final activity = _activity(date: DateTime(2026, 8, 5));

      expect(activity.startDate, DateTime(2026, 8, 5));
      expect(activity.endDate, DateTime(2026, 8, 5));
      expect(activity.date, activity.startDate);
    });

    // REQ-051: an activity with neither a start date nor a legacy date cannot be built.
    test('should throw when neither start date nor date is given', () {
      expect(_activity, throwsArgumentError);
    });

    // REQ-051: an activity from 30/06/2027 to 02/07/2027 belongs to the Lions year of its start date.
    test('should take lions year from start date', () {
      final activity = _activity(startDate: DateTime(2027, 6, 30), endDate: DateTime(2027, 7, 2));

      expect(activity.lionsYear.label, '2026-2027');
    });

    // REQ-051: activities with the same fields are equal, and changing the start or end date makes them different.
    test('should compare by value including start and end date', () {
      Activity build() => _activity(startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22));
      final activity = build();

      expect(build(), activity);
      expect(build().hashCode, activity.hashCode);

      final variants = [
        activity.copyWith(startDate: DateTime(2026, 12, 21)),
        activity.copyWith(endDate: DateTime(2026, 12, 23)),
        activity.copyWith(id: 'a2'),
        activity.copyWith(clubId: 'c2'),
        activity.copyWith(activityTypeId: 't2'),
        activity.copyWith(typeName: 'Reunião ordinária'),
        activity.copyWith(name: 'Campanha de Natal'),
        activity.copyWith(points: 20),
        activity.copyWith(canceledAt: DateTime(2026, 12, 23)),
        activity.copyWith(note: 'Entrega de agasalhos'),
        activity.copyWith(globalCauseId: 'g1'),
        activity.copyWith(globalCauseName: 'Fome'),
        activity.copyWith(attendanceCount: 3),
      ];
      for (final variant in variants) {
        expect(variant, isNot(activity));
      }
    });

    // REQ-051: copying an activity changes only the given field and keeps the other dates.
    test('should keep dates when copying other fields', () {
      final activity = _activity(startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 20));

      final extended = activity.copyWith(endDate: DateTime(2026, 12, 22));
      expect(extended.startDate, DateTime(2026, 12, 20));
      expect(extended.endDate, DateTime(2026, 12, 22));

      final attended = extended.copyWith(attendanceCount: 3);
      expect(attended.startDate, DateTime(2026, 12, 20));
      expect(attended.endDate, DateTime(2026, 12, 22));
      expect(attended.attendanceCount, 3);
    });
  });
}
