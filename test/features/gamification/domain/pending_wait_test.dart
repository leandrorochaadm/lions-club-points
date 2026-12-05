import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/gamification/domain/entities/pending_wait.dart';

void main() {
  // João marked the "Reunião ordinária" of 08/05 at noon on the São Paulo clock (15h UTC).
  final markedOn0805 = DateTime.utc(2026, 8, 5, 15);

  Attendance attendance({
    AttendanceStatus status = AttendanceStatus.pending,
    DateTime? createdAt,
    bool withoutCreatedAt = false,
  }) => Attendance(
    id: 'att-joao',
    activityId: 'act-ordinary',
    memberId: 'mem-joao',
    day: DateTime(2026, 8, 5),
    status: status,
    activityName: 'Reunião ordinária',
    points: 10,
    createdAt: withoutCreatedAt ? null : createdAt ?? markedOn0805,
  );

  /// Noon of [day] of August 2026 on the São Paulo clock.
  DateTime todayAt(int day) => DateTime.utc(2026, 8, day, 15);

  int? daysWaiting(Attendance attendance, DateTime now, {ClubTimeZone timeZone = ClubTimeZone.saoPaulo}) =>
      PendingWait.daysWaiting(attendance: attendance, now: now, timeZone: timeZone);

  bool showsNotice(Attendance attendance, DateTime now, {ClubTimeZone timeZone = ClubTimeZone.saoPaulo}) =>
      PendingWait.showsNotice(attendance: attendance, now: now, timeZone: timeZone);

  group('PendingWait', () {
    test('should show the notice from 3 days of wait on', () {
      expect(PendingWait.minWaitDaysForNotice, 3);
    });

    // REQ-086: João's attendance pending for 2 days (marked on 08/05, today 08/07): 0 notices
    test('should count 2 days and show no notice when marked on 08/05 and today is 08/07', () {
      expect(daysWaiting(attendance(), todayAt(7)), 2);
      expect(showsNotice(attendance(), todayAt(7)), isFalse);
    });

    // REQ-086: João's attendance pending for 3 days (marked on 08/05, today 08/08):
    // 1 notice "Sua presença espera a aprovação há 3 dias"
    test('should count 3 days and show the notice when marked on 08/05 and today is 08/08', () {
      expect(daysWaiting(attendance(), todayAt(8)), 3);
      expect(showsNotice(attendance(), todayAt(8)), isTrue);
    });

    // REQ-086: João's attendance pending for 4 days (marked on 08/05, today 08/09):
    // "Sua presença espera a aprovação há 4 dias"
    test('should count 4 days and show the notice when marked on 08/05 and today is 08/09', () {
      expect(daysWaiting(attendance(), todayAt(9)), 4);
      expect(showsNotice(attendance(), todayAt(9)), isTrue);
    });

    // REQ-086: approved attendance, marked 10 days ago: 0 notices
    test('should not count a wait nor show the notice for an attendance approved 10 days after marking', () {
      final approved = attendance(status: AttendanceStatus.approved);

      expect(daysWaiting(approved, todayAt(15)), isNull);
      expect(showsNotice(approved, todayAt(15)), isFalse);
    });

    // REQ-086: only a pending attendance waits for approval
    test('should not count a wait for a rejected or canceled attendance', () {
      for (final status in [AttendanceStatus.rejected, AttendanceStatus.canceled]) {
        expect(daysWaiting(attendance(status: status), todayAt(15)), isNull, reason: '$status');
        expect(showsNotice(attendance(status: status), todayAt(15)), isFalse, reason: '$status');
      }
    });

    // REQ-086: without the instant of the marking there is no wait to show
    test('should not count a wait for a pending attendance without createdAt', () {
      final unknown = attendance(withoutCreatedAt: true);

      expect(daysWaiting(unknown, todayAt(15)), isNull);
      expect(showsNotice(unknown, todayAt(15)), isFalse);
    });

    // REQ-086: an attendance marked today waits 0 days
    test('should count 0 days for an attendance marked today', () {
      expect(daysWaiting(attendance(), DateTime.utc(2026, 8, 5, 23)), 0);
    });

    // REQ-086, REQ-073: N counts calendar days on the club clock, not hours
    test('should count calendar days on the club clock', () {
      // Marked at 23h30 of 08/05 in Ji-Paraná (UTC-4), which is 03h30 of 08/06 in UTC.
      final lateNight = attendance(createdAt: DateTime.utc(2026, 8, 6, 3, 30));
      // 00h10 of 08/08 in Ji-Paraná, barely more than 2 days later.
      final earlyMorning = DateTime.utc(2026, 8, 8, 4, 10);

      expect(daysWaiting(lateNight, earlyMorning, timeZone: ClubTimeZone.portoVelho), 3);
      expect(showsNotice(lateNight, earlyMorning, timeZone: ClubTimeZone.portoVelho), isTrue);
      // On the Brasília clock the same marking is already on 08/06: 2 days, no notice.
      expect(daysWaiting(lateNight, earlyMorning), 2);
      expect(showsNotice(lateNight, earlyMorning), isFalse);
    });

    // REQ-086: a marking ahead of the device clock counts as today
    test('should never count negative days', () {
      expect(daysWaiting(attendance(createdAt: DateTime.utc(2026, 8, 9, 15)), todayAt(7)), 0);
    });
  });
}
