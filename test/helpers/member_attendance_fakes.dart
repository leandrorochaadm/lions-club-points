import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

class FakeMemberAttendanceRepository implements MemberAttendanceRepository {
  /// How many times [mark] was called.
  int calls = 0;

  /// Every activity and day received by [mark].
  final List<({String activityId, DateTime day})> marked = [];

  /// The answer of [mark]; null means the attendance was saved.
  Result<AttendanceMarkError?>? result;

  /// When set, [mark] only answers once it completes.
  Completer<Result<AttendanceMarkError?>>? held;

  @override
  Future<Result<AttendanceMarkError?>> mark({required String activityId, required DateTime day}) {
    calls++;
    marked.add((activityId: activityId, day: day));
    return held?.future ?? Future.value(result ?? const Result<AttendanceMarkError?>.success(null));
  }

  /// How many times [undo] was called.
  int undoCalls = 0;

  /// Every attendance id received by [undo].
  final List<String> undone = [];

  /// The answer of [undo]; null means the attendance was deleted.
  Result<AttendanceUndoError?>? undoResult;

  /// When set, [undo] only answers once it completes.
  Completer<Result<AttendanceUndoError?>>? undoHeld;

  @override
  Future<Result<AttendanceUndoError?>> undo(String attendanceId) {
    undoCalls++;
    undone.add(attendanceId);
    return undoHeld?.future ?? Future.value(undoResult ?? const Result<AttendanceUndoError?>.success(null));
  }
}
