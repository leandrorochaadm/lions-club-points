import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';

/// Attendances as handled by the board.
abstract interface class AttendanceApprovalRepository {
  // REQ-034
  Future<Result<List<PendingAttendance>>> pending();
}
