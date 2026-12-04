import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_my_attendances.dart';

import '../../../helpers/member_attendance_fakes.dart';

Attendance _attendance(
  String id, {
  DateTime? day,
  AttendanceStatus status = AttendanceStatus.approved,
  String activityName = 'Reunião',
}) => Attendance(
  id: id,
  activityId: 'act-$id',
  memberId: 'mem-joao',
  day: day ?? DateTime(2026, 8, 5),
  status: status,
  activityName: activityName,
  points: 10,
);

/// [count] attendances, one per day, from the newest to the oldest.
List<Attendance> _attendances(int count) => [
  for (var i = 0; i < count; i++) _attendance('att-$i', day: DateTime(2026, 10, 20 - i)),
];

void main() {
  group('ListMyAttendances', () {
    late FakeMemberAttendanceRepository repository;
    late ListMyAttendances listMyAttendances;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      listMyAttendances = ListMyAttendances(repository);
    });

    test('should show 20 attendances per page', () {
      expect(ListMyAttendances.pageSize, 20);
    });

    // REQ-027: João with 45 attendances opens the screen: 20 shown, with "Ver mais"
    test('should return 20 attendances and more when the member has 45', () async {
      repository.attendances = _attendances(45);

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, repository.attendances.sublist(0, 20));
      expect(page.hasMore, isTrue);
      expect(repository.listed, [(limit: 21, offset: 0)]);
    });

    // REQ-027: João with 45 attendances taps "Ver mais" once: 40 shown, with "Ver mais"
    test('should return the next 20 and more when offset is 20', () async {
      repository.attendances = _attendances(45);

      final page = (await listMyAttendances(offset: 20)).valueOrNull!;

      expect(page.items, repository.attendances.sublist(20, 40));
      expect(page.hasMore, isTrue);
      expect(repository.listed, [(limit: 21, offset: 20)]);
    });

    // REQ-027: João with 45 attendances taps "Ver mais" twice: 45 shown, without "Ver mais"
    test('should return the last 5 without more when offset is 40', () async {
      repository.attendances = _attendances(45);

      final page = (await listMyAttendances(offset: 40)).valueOrNull!;

      expect(page.items, repository.attendances.sublist(40));
      expect(page.items, hasLength(5));
      expect(page.hasMore, isFalse);
      expect(repository.listed, [(limit: 21, offset: 40)]);
    });

    // REQ-027: João with 20 attendances: 20 shown, 0 "Ver mais" buttons
    test('should not have more when the member has exactly 20', () async {
      repository.attendances = _attendances(20);

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, hasLength(20));
      expect(page.hasMore, isFalse);
    });

    // REQ-027: João with 21 attendances: 20 shown, 1 "Ver mais" button
    test('should have more when the member has 21', () async {
      repository.attendances = _attendances(21);

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, hasLength(20));
      expect(page.hasMore, isTrue);
    });

    // REQ-027: the board registered João's attendance on 10/20: 1 "approved" attendance in his list
    test('should keep the approved attendance launched by the board', () async {
      repository.attendances = [_attendance('att-1', day: DateTime(2026, 10, 20))];

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, hasLength(1));
      expect(page.items.single.status, AttendanceStatus.approved);
    });

    // REQ-027: on 10/20, the meeting of 08/05, out of the activity list: "Reunião de 5 de agosto — approved", 1 item
    test('should keep an attendance whose activity left the activity list', () async {
      repository.attendances = [
        _attendance('att-1', day: DateTime(2026, 8, 5), activityName: 'Reunião de 5 de agosto'),
      ];

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, hasLength(1));
      expect(page.items.single.activityName, 'Reunião de 5 de agosto');
      expect(page.items.single.status, AttendanceStatus.approved);
      expect(page.items.single.points, 10);
    });

    // REQ-027: new member without any attendance: 0 items
    test('should return an empty page when the member has no attendances', () async {
      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });

    // REQ-027: the attendances of every year are shown from the newest to the oldest, as the server sorted them
    test('should keep the order received from the repository', () async {
      repository.attendances = [
        _attendance('att-b', day: DateTime(2026, 8, 12)),
        _attendance('att-c', day: DateTime(2026, 8, 5)),
        _attendance('att-a', day: DateTime(2024, 3, 1)),
      ];

      final page = (await listMyAttendances()).valueOrNull!;

      expect(page.items.map((item) => item.id), ['att-b', 'att-c', 'att-a']);
    });

    // REQ-027: without connection or on a server error the list fails instead of looking empty
    test('should return the failure when the repository fails', () async {
      for (final failure in const [NetworkFailure(), UnexpectedFailure()]) {
        repository.listResult = Result.failure(failure);

        final result = await listMyAttendances();

        expect(result.isSuccess, isFalse);
        expect(result.failureOrNull, same(failure));
      }
    });
  });
}
