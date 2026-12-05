import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

/// Approves one pending or rejected attendance. A null value means it was approved.
class ApproveAttendance {
  const ApproveAttendance(this._repository);

  final AttendanceApprovalRepository _repository;

  // REQ-035, REQ-046: only a pending or rejected attendance is approved; the database repeats the rule.
  // REQ-032: approving does not notify the member on the phone; the member sees it in My attendances.
  Future<Result<AttendanceApprovalError?>> call(Attendance attendance) async {
    if (!attendance.status.canBeApproved) return const Result.success(AttendanceApprovalError.notPending);
    return _repository.approve(attendance.id);
  }
}
