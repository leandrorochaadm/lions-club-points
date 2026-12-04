import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

class AttendanceApprovalRepositoryImpl implements AttendanceApprovalRepository {
  const AttendanceApprovalRepositoryImpl(this._remote);

  final AttendanceApprovalRemoteDataSource _remote;

  @override
  Future<Result<List<PendingAttendance>>> pending() => guard(_remote.pending);
}
