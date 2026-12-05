import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';

import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';

import '../../../helpers/pending_attendance_fixtures.dart';

void main() {
  group('PendingAttendanceGroup', () {
    PendingAttendanceGroup group({bool otherActivity = false, int count = 2}) => PendingAttendanceGroup(
      activity: otherActivity ? campaign : meeting,
      attendances: pendingAttendancesOf(meeting, count),
    );

    // REQ-034: each group shows its number
    test('should count its attendances', () {
      expect(group(count: 25).count, 25);
      expect(group(count: 8).count, 8);
    });

    // REQ-034: groups with the same activity and attendances are the same group
    test('should compare by value', () {
      expect(group(), group());
      expect(group().hashCode, group().hashCode);
      expect(group(otherActivity: true), isNot(group()));
      expect(group(count: 3), isNot(group()));
    });
  });

  group('PendingApprovals', () {
    final request = requestCreatedAt('r1', DateTime.utc(2026, 12, 1, 12));

    PendingAttendanceGroup meetingGroup() =>
        PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 1));

    // REQ-034: nothing pending means no group and no membership request
    test('should be empty only without groups and requests', () {
      expect(const PendingApprovals().isEmpty, isTrue);
      expect(PendingApprovals(attendanceGroups: [meetingGroup()]).isEmpty, isFalse);
      expect(PendingApprovals(membershipRequests: [request]).isEmpty, isFalse);
    });

    // REQ-034: pending approvals with the same groups and requests are the same
    test('should compare by value', () {
      PendingApprovals full() => PendingApprovals(attendanceGroups: [meetingGroup()], membershipRequests: [request]);

      expect(full(), full());
      expect(full().hashCode, full().hashCode);
      expect(PendingApprovals(attendanceGroups: [meetingGroup()]), isNot(full()));
      expect(PendingApprovals(membershipRequests: [request]), isNot(full()));
    });

    final twoRequests = [request, requestCreatedAt('r2', DateTime.utc(2026, 12, 1, 13))];

    // REQ-038: 25 pending attendances and 2 membership requests: "25 presenças e 2 cadastros para aprovar"
    test('should count 25 attendances and 2 requests when there are 25 pending attendances and 2 requests', () {
      final pending = PendingApprovals(
        attendanceGroups: [
          PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 20)),
          PendingAttendanceGroup(activity: campaign, attendances: pendingAttendancesOf(campaign, 5)),
        ],
        membershipRequests: twoRequests,
      );

      expect(pending.attendanceCount, 25);
      expect(pending.membershipRequestCount, 2);
      expect(pending.totalCount, 27);
    });

    // REQ-038: 5 pending attendances and 0 requests: "5 presenças para aprovar"
    test('should count 5 attendances and 0 requests when there are no requests', () {
      final pending = PendingApprovals(
        attendanceGroups: [PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 5))],
      );

      expect(pending.attendanceCount, 5);
      expect(pending.membershipRequestCount, 0);
      expect(pending.totalCount, 5);
    });

    // REQ-038: nothing pending: every count is zero
    test('should count zero when nothing is pending', () {
      const pending = PendingApprovals();

      expect(pending.attendanceCount, 0);
      expect(pending.membershipRequestCount, 0);
      expect(pending.totalCount, 0);
    });
  });

  group('PendingApprovals waiting members', () {
    // "Today" is 11/08: noon on the São Paulo clock.
    final now = DateTime.utc(2026, 8, 11, 15);

    PendingApprovals pendingOf(List<PendingAttendance> attendances, {List<PendingAttendance> others = const []}) =>
        PendingApprovals(
          attendanceGroups: [
            PendingAttendanceGroup(activity: meeting, attendances: attendances),
            if (others.isNotEmpty) PendingAttendanceGroup(activity: campaign, attendances: others),
          ],
        );

    // REQ-083: 25 pending attendances of 8 members, the oldest marked on 08/05, today 08/11:
    // "8 associados esperam para ver os pontos" and "A mais antiga espera há 6 dias"
    test('should count 8 waiting members and 6 days for 25 attendances of 8 members since 08/05', () {
      final members = [for (var i = 1; i <= 8; i++) memberNamed('mem-$i', 'Associado $i')];
      final meetingAttendances = [
        for (var i = 0; i < 20; i++)
          pendingAttendanceOf(
            'meeting-$i',
            activity: meeting,
            member: members[i % 8],
            // The oldest one is marked on 08/05; the others on the following days.
            createdAt: i == 0 ? DateTime.utc(2026, 8, 5, 15) : DateTime.utc(2026, 8, 6 + i % 5, 15),
          ),
      ];
      final campaignAttendances = [
        for (var i = 0; i < 5; i++)
          pendingAttendanceOf(
            'campaign-$i',
            activity: campaign,
            member: members[i],
            createdAt: DateTime.utc(2026, 8, 9, 20),
          ),
      ];
      final pending = pendingOf(meetingAttendances, others: campaignAttendances);

      expect(pending.attendanceCount, 25);
      expect(pending.waitingMemberCount, 8);
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), 6);
    });

    // REQ-083: João with 2 pending attendances and nobody else, the oldest from yesterday:
    // "1 associado espera para ver os pontos" and "A mais antiga espera há 1 dia"
    test('should count 1 waiting member and 1 day for 2 attendances of João, the oldest from yesterday', () {
      final joao = memberNamed('mem-joao', 'João');
      final pending = pendingOf([
        pendingAttendanceOf('att-1', activity: meeting, member: joao, createdAt: DateTime.utc(2026, 8, 10, 22)),
        pendingAttendanceOf('att-2', activity: campaign, member: joao, createdAt: DateTime.utc(2026, 8, 11, 12)),
      ]);

      expect(pending.waitingMemberCount, 1);
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), 1);
    });

    // REQ-083: 3 pending attendances marked today: 0 days, "A mais antiga é de hoje"
    test('should count 0 days when every attendance was marked today', () {
      final pending = pendingOf([
        pendingAttendanceOf('att-1', activity: meeting, createdAt: DateTime.utc(2026, 8, 11, 3)),
        pendingAttendanceOf('att-2', activity: meeting, createdAt: DateTime.utc(2026, 8, 11, 10)),
        pendingAttendanceOf('att-3', activity: meeting, createdAt: DateTime.utc(2026, 8, 11, 14)),
      ]);

      expect(pending.waitingMemberCount, 3);
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), 0);
    });

    // REQ-083: 0 pending attendances and 2 membership requests: 0 phrases
    test('should count no waiting member and no wait when only membership requests are pending', () {
      final pending = PendingApprovals(
        membershipRequests: [
          requestCreatedAt('r1', DateTime.utc(2026, 8, 1, 12)),
          requestCreatedAt('r2', DateTime.utc(2026, 8, 2, 12)),
        ],
      );

      expect(pending.totalCount, 2);
      expect(pending.waitingMemberCount, 0);
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), isNull);
    });

    // REQ-083: nothing pending: no waiting member and no wait
    test('should count no waiting member and no wait when nothing is pending', () {
      const pending = PendingApprovals();

      expect(pending.waitingMemberCount, 0);
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), isNull);
    });

    // REQ-083: attendance marked at 23h30 of 08/05 in Ji-Paraná (00h30 of 08/06 in Brasília), today 08/11:
    // "A mais antiga espera há 6 dias"
    test('should count 6 days on the Ji-Paraná clock for an attendance marked at 23h30 of 08/05', () {
      // 23h30 of 08/05 in Ji-Paraná (UTC-4) is 03h30 of 08/06 in UTC.
      final markedAt = DateTime.utc(2026, 8, 6, 3, 30);
      final pending = pendingOf([pendingAttendanceOf('att-1', activity: meeting, createdAt: markedAt)]);

      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.portoVelho), 6);
      // On the Brasília clock the same instant is already 08/06: one day less.
      expect(pending.oldestWaitDays(now: now, timeZone: ClubTimeZone.saoPaulo), 5);
    });

    // REQ-083: "today" is the day of the club clock, not of UTC
    test('should count today on the club clock when UTC is already on the next day', () {
      // 22h of 08/10 in São Paulo is 01h of 08/11 in UTC.
      final lateNight = DateTime.utc(2026, 8, 11, 1);
      final pending = pendingOf([
        pendingAttendanceOf('att-1', activity: meeting, createdAt: DateTime.utc(2026, 8, 10, 12)),
      ]);

      expect(pending.oldestWaitDays(now: lateNight, timeZone: ClubTimeZone.saoPaulo), 0);
    });

    // REQ-083: 8 members waiting, the board approves the attendances of 1 of them: 7 members
    test('should count 7 waiting members after the attendances of 1 of 8 members are approved', () {
      final members = [for (var i = 1; i <= 8; i++) memberNamed('mem-$i', 'Associado $i')];
      List<PendingAttendance> of(Iterable<int> indexes) => [
        for (final i in indexes)
          pendingAttendanceOf('att-$i', activity: meeting, member: members[i], createdAt: DateTime.utc(2026, 8, 8)),
      ];

      expect(pendingOf(of(Iterable<int>.generate(8))).waitingMemberCount, 8);
      expect(pendingOf(of(Iterable<int>.generate(7))).waitingMemberCount, 7);
    });
  });

  group('PendingApprovals.isClearedBy', () {
    final request = requestCreatedAt('r1', DateTime.utc(2026, 12, 1, 12));

    PendingApprovals attendancesOf(int count) => PendingApprovals(
      attendanceGroups: [PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, count))],
    );

    // REQ-084: 1 pending attendance and 0 requests, the board approves: 1 "Tudo em dia!"
    test('should be cleared when the only pending attendance leaves the list', () {
      expect(const PendingApprovals().isClearedBy(before: attendancesOf(1)), isTrue);
    });

    // REQ-084: 25 pending attendances, the board taps "Aprovar todas": 1 "Tudo em dia!"
    test('should be cleared when 25 pending attendances leave the list at once', () {
      expect(const PendingApprovals().isClearedBy(before: attendancesOf(25)), isTrue);
    });

    // REQ-084: 0 pending attendances and 1 membership request, the board approves the request: 1 "Tudo em dia!"
    test('should be cleared when the only membership request leaves the list', () {
      expect(const PendingApprovals().isClearedBy(before: PendingApprovals(membershipRequests: [request])), isTrue);
    });

    // REQ-084: 1 pending attendance and 1 membership request, the board approves the attendance: 0 celebrations
    test('should not be cleared while a membership request is still pending', () {
      final before = PendingApprovals(
        attendanceGroups: attendancesOf(1).attendanceGroups,
        membershipRequests: [request],
      );
      final after = PendingApprovals(membershipRequests: [request]);

      expect(after.isClearedBy(before: before), isFalse);
    });

    // REQ-084: the board opens the pending approvals already empty: 0 celebrations
    test('should not be cleared when the list was already empty', () {
      expect(const PendingApprovals().isClearedBy(before: const PendingApprovals()), isFalse);
    });

    // REQ-084: attendances still pending after a decision: no celebration
    test('should not be cleared while attendances are still pending', () {
      expect(attendancesOf(24).isClearedBy(before: attendancesOf(25)), isFalse);
    });
  });
}
