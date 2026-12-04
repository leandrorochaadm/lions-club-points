import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

/// Reads one page of the attendances of the signed-in member.
// REQ-027
class ListMyAttendances {
  const ListMyAttendances(this._repository);

  // REQ-027
  static const int pageSize = 20;

  final MemberAttendanceRepository _repository;

  // REQ-027
  // REQ-028
  Future<Result<AttendancePage>> call({int offset = 0, AttendanceStatus? status}) async {
    // One extra item tells whether there is a next page.
    final result = await _repository.listMine(limit: pageSize + 1, offset: offset, status: status);
    return result.map(
      (attendances) =>
          AttendancePage(items: attendances.take(pageSize).toList(), hasMore: attendances.length > pageSize),
    );
  }
}
