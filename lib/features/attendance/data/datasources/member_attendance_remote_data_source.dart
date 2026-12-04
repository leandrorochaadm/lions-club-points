import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/models/attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the attendance of the signed-in member.
class MemberAttendanceRemoteDataSource with RemoteDataSource {
  MemberAttendanceRemoteDataSource(this._client);

  static const String markFunction = 'mark_my_attendance';
  static const String activityIdParam = 'p_activity_id';
  static const String dayParam = 'p_day';
  static const String markedResult = 'marked';
  static const String undoFunction = 'undo_my_attendance';
  static const String attendanceIdParam = 'p_attendance_id';
  static const String undoneResult = 'undone';
  static const String listMineFunction = 'my_attendances';
  static const String limitParam = 'p_limit';
  static const String offsetParam = 'p_offset';
  static const String statusParam = 'p_status';

  final SupabaseClient _client;

  // REQ-022
  Future<AttendanceMarkError?> mark({required String activityId, required DateTime day}) => run(() async {
    final result = await _client.rpc<String>(markFunction, params: {activityIdParam: activityId, dayParam: _date(day)});
    return result == markedResult ? null : AttendanceMarkError.fromApi(result);
  });

  // REQ-023
  Future<AttendanceUndoError?> undo(String attendanceId) => run(() async {
    final result = await _client.rpc<String>(undoFunction, params: {attendanceIdParam: attendanceId});
    return result == undoneResult ? null : AttendanceUndoError.fromApi(result);
  });

  // REQ-027
  // REQ-028
  Future<List<Attendance>> listMine({required int limit, required int offset, AttendanceStatus? status}) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          listMineFunction,
          params: {limitParam: limit, offsetParam: offset, if (status != null) statusParam: status.apiValue},
        );
        return [for (final row in rows) AttendanceModel.fromJson(row as Map<String, dynamic>).toEntity()];
      });

  /// `yyyy-MM-dd`, without time or time zone.
  static String _date(DateTime day) => day.toIso8601String().substring(0, 10);
}
