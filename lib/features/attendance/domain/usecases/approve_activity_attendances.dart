import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

/// Approves every pending attendance of one activity.
class ApproveActivityAttendances {
  const ApproveActivityAttendances(this._repository);

  final AttendanceApprovalRepository _repository;

  // REQ-035
  Future<Result<void>> call(String activityId) => _repository.approveAllOf(activityId);
}
