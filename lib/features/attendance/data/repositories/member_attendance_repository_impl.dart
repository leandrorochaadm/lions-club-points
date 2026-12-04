import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

class MemberAttendanceRepositoryImpl implements MemberAttendanceRepository {
  const MemberAttendanceRepositoryImpl(this._remote);

  final MemberAttendanceRemoteDataSource _remote;

  @override
  Future<Result<AttendanceMarkError?>> mark({required String activityId, required DateTime day}) =>
      guard(() => _remote.mark(activityId: activityId, day: day));

  @override
  Future<Result<AttendanceUndoError?>> undo(String attendanceId) => guard(() => _remote.undo(attendanceId));

  @override
  Future<Result<List<Attendance>>> listMine({required int limit, required int offset, AttendanceStatus? status}) =>
      guard(() => _remote.listMine(limit: limit, offset: offset, status: status));
}
