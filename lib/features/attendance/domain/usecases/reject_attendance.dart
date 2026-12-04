import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

/// Rejects one pending attendance. A null value means it was rejected.
class RejectAttendance {
  const RejectAttendance(this._repository);

  final AttendanceApprovalRepository _repository;

  // REQ-036: only a pending attendance is rejected, and then it counts no points; the database repeats the rule.
  // REQ-032: rejecting does not notify the member on the phone; the member sees it in My attendances.
  Future<Result<AttendanceApprovalError?>> call(Attendance attendance) async {
    if (!attendance.status.canBeRejected) return const Result.success(AttendanceApprovalError.notPending);
    return _repository.reject(attendance.id);
  }
}
