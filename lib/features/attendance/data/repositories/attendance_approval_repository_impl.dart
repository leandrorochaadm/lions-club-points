import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

class AttendanceApprovalRepositoryImpl implements AttendanceApprovalRepository {
  const AttendanceApprovalRepositoryImpl(this._remote);

  final AttendanceApprovalRemoteDataSource _remote;

  @override
  Future<Result<List<PendingAttendance>>> pending() => guard(_remote.pending);

  @override
  Future<Result<List<Attendance>>> ofActivity(String activityId) => guard(() => _remote.ofActivity(activityId));

  @override
  Future<Result<AttendanceApprovalError?>> approve(String attendanceId) => guard(() => _remote.approve(attendanceId));

  @override
  Future<Result<void>> approveAllOf(String activityId) => guard(() => _remote.approveAllOf(activityId));

  @override
  Future<Result<AttendanceApprovalError?>> reject(String attendanceId) => guard(() => _remote.reject(attendanceId));
}
