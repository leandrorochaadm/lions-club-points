import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

Activity activityOn(String id, String name, DateTime date, {DateTime? canceledAt}) => Activity(
  id: id,
  clubId: 'club-a',
  activityTypeId: 'type-1',
  typeName: 'Reunião',
  name: name,
  startDate: date,
  endDate: date,
  points: 10,
  canceledAt: canceledAt,
);

final Activity meeting = activityOn('act-meeting', 'Reunião de 5 de agosto', DateTime(2026, 8, 5));
final Activity campaign = activityOn('act-campaign', 'Campanha de 9 de agosto', DateTime(2026, 8, 9));

Member memberNamed(String id, String firstName, [String lastName = 'Silva']) =>
    Member(id: id, clubId: 'club-a', firstName: firstName, lastName: lastName);

PendingAttendance pendingAttendanceOf(
  String id, {
  required Activity activity,
  Member? member,
  DateTime? day,
  AttendanceStatus status = AttendanceStatus.pending,
}) {
  final owner = member ?? memberNamed('member-$id', 'João');
  return PendingAttendance(
    attendance: Attendance(
      id: id,
      activityId: activity.id,
      memberId: owner.id,
      day: day ?? activity.startDate,
      status: status,
    ),
    member: owner,
    activity: activity,
  );
}

List<PendingAttendance> pendingAttendancesOf(Activity activity, int count) => [
  for (var i = 0; i < count; i++) pendingAttendanceOf('${activity.id}-$i', activity: activity),
];

MembershipRequest requestCreatedAt(String id, DateTime createdAt) => MembershipRequest(
  id: id,
  clubId: 'club-a',
  fullName: 'Carlos Pereira',
  whatsApp: '69999990004',
  status: MembershipRequestStatus.pending,
  createdAt: createdAt,
);
