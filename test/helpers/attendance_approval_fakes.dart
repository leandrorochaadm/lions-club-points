import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';

class FakeAttendanceApprovalRepository implements AttendanceApprovalRepository {
  /// How many times [pending] was called.
  int pendingCalls = 0;

  /// The pending attendances answered by [pending].
  List<PendingAttendance> pendingAttendances = [];

  /// The answer of [pending]; null means a success with [pendingAttendances].
  Result<List<PendingAttendance>>? pendingResult;

  /// When set, [pending] only answers once it completes.
  Completer<Result<List<PendingAttendance>>>? pendingHeld;

  @override
  Future<Result<List<PendingAttendance>>> pending() {
    pendingCalls++;
    if (pendingHeld case final held?) return held.future;
    return Future.value(pendingResult ?? Result<List<PendingAttendance>>.success(pendingAttendances));
  }
}
