import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';

/// The approved attendances seen on a device, kept in memory and apart by member.
class FakeSeenApprovalRepository implements SeenApprovalRepository {
  FakeSeenApprovalRepository({Map<String, Set<String>>? seen}) : seen = {...?seen};

  /// The seen attendance ids by member id; a member without an entry never signed in on this device.
  final Map<String, Set<String>> seen;

  /// Every member id and ids received by [save], one per call.
  final List<({String memberId, Set<String> ids})> saved = [];

  @override
  Set<String>? seenOf(String memberId) => seen[memberId];

  @override
  void save(String memberId, Set<String> ids) {
    saved.add((memberId: memberId, ids: ids));
    seen[memberId] = {...ids};
  }
}

/// An attendance of [memberId] worth [points], approved unless [status] says otherwise.
Attendance celebrationAttendance(
  String id, {
  required int points,
  String memberId = 'joao',
  AttendanceStatus status = AttendanceStatus.approved,
}) => Attendance(
  id: id,
  activityId: 'activity-$id',
  memberId: memberId,
  day: DateTime(2026, 8, 19),
  status: status,
  activityName: 'Reunião de $id',
  points: points,
);
