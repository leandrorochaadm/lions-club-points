import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the attendance of the signed-in member.
class MemberAttendanceRemoteDataSource with RemoteDataSource {
  MemberAttendanceRemoteDataSource(this._client);

  static const String markFunction = 'mark_my_attendance';
  static const String activityIdParam = 'p_activity_id';
  static const String dayParam = 'p_day';
  static const String markedResult = 'marked';

  final SupabaseClient _client;

  // REQ-022
  Future<AttendanceMarkError?> mark({required String activityId, required DateTime day}) => run(() async {
    final result = await _client.rpc<String>(markFunction, params: {activityIdParam: activityId, dayParam: _date(day)});
    return result == markedResult ? null : AttendanceMarkError.fromApi(result);
  });

  /// `yyyy-MM-dd`, without time or time zone.
  static String _date(DateTime day) => day.toIso8601String().substring(0, 10);
}
