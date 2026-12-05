import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/models/attendance_model.dart';
import 'package:lions_club_points/features/attendance/data/models/pending_attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access of the board to the attendances of the club.
class AttendanceApprovalRemoteDataSource with RemoteDataSource {
  AttendanceApprovalRemoteDataSource(this._client);

  static const String table = 'attendance';
  static const String idColumn = 'id';
  static const String activityIdColumn = 'activity_id';
  static const String statusColumn = 'status';
  static const String dayColumn = 'day';
  static const String activityDateColumn = 'date';
  static const String memberRelation = 'member';
  static const String activityRelation = 'activity';
  static const String activityCanceledAtFilter = 'activity.canceled_at';
  static const String pendingColumns =
      'id, activity_id, member_id, day, status, created_at, '
      'member:member_id(id, club_id, first_name, last_name, active), '
      'activity:activity_id(id, club_id, activity_type_id, name, date, end_date, points, canceled_at, '
      'activity_type:activity_type_id(name))';

  static const String activityAttendanceColumns = 'id, activity_id, member_id, day, status, activity:activity_id(date)';

  /// The statuses that an approval of one attendance accepts.
  // REQ-046
  static final List<String> approvableStatuses = [
    for (final status in AttendanceStatus.values)
      if (status.canBeApproved) status.apiValue,
  ];

  final SupabaseClient _client;

  /// The row level security restricts the rows to the club of the board.
  // REQ-034
  Future<List<PendingAttendance>> pending() => run(() async {
    // REQ-054: a canceled activity comes back as a null embed, and the row is skipped below.
    final rows = await _client
        .from(table)
        .select(pendingColumns)
        .eq(statusColumn, AttendanceStatus.pending.apiValue)
        .isFilter(activityCanceledAtFilter, null);
    return [
      for (final row in rows)
        if (row[memberRelation] != null && row[activityRelation] != null)
          PendingAttendanceModel.fromJson(row).toEntity(),
    ];
  });

  /// Only the attendances of the start day of the activity, in every status.
  // REQ-044
  Future<List<Attendance>> ofActivity(String activityId) => run(() async {
    final rows = await _client.from(table).select(activityAttendanceColumns).eq(activityIdColumn, activityId);
    return [
      for (final row in rows)
        // REQ-021
        if (row[activityRelation] case final Map<String, dynamic> activity
            when row[dayColumn] == activity[activityDateColumn])
          AttendanceModel.fromJson(row).toEntity(),
    ];
  });

  /// No row updated means the attendance can no longer be approved.
  // REQ-035
  Future<AttendanceApprovalError?> approve(String attendanceId) => run(() async {
    final rows = await _client
        .from(table)
        .update(_approved)
        .eq(idColumn, attendanceId)
        // REQ-046: written by hand because `inFilter` quotes each value.
        .filter(statusColumn, 'in', '(${approvableStatuses.join(',')})')
        .select(idColumn);
    return rows.isEmpty ? AttendanceApprovalError.notPending : null;
  });

  // REQ-035
  Future<void> approveAllOf(String activityId) => run(() async {
    await _client
        .from(table)
        .update(_approved)
        .eq(activityIdColumn, activityId)
        .eq(statusColumn, AttendanceStatus.pending.apiValue)
        .select(idColumn);
  });

  /// No row updated means the attendance is no longer pending.
  // REQ-036
  Future<AttendanceApprovalError?> reject(String attendanceId) => run(() async {
    final rows = await _client
        .from(table)
        .update({statusColumn: AttendanceStatus.rejected.apiValue})
        .eq(idColumn, attendanceId)
        .eq(statusColumn, AttendanceStatus.pending.apiValue)
        .select(idColumn);
    return rows.isEmpty ? AttendanceApprovalError.notPending : null;
  });

  Map<String, String> get _approved => {statusColumn: AttendanceStatus.approved.apiValue};
}
