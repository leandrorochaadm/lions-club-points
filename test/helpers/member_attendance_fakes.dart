import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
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

  /// How many times [listMine] was called.
  int listCalls = 0;

  /// Every limit and offset received by [listMine].
  final List<({int limit, int offset})> listed = [];

  /// Every status filter received by [listMine], one per call; null means every status.
  final List<AttendanceStatus?> listedStatuses = [];

  /// The attendances of the member, newest first, paged by [listMine].
  List<Attendance> attendances = [];

  /// The answer of [listMine]; null means a page of [attendances].
  Result<List<Attendance>>? listResult;

  /// When set, [listMine] only answers once it completes.
  Completer<Result<List<Attendance>>>? listHeld;

  @override
  Future<Result<List<Attendance>>> listMine({required int limit, required int offset, AttendanceStatus? status}) {
    listCalls++;
    listed.add((limit: limit, offset: offset));
    listedStatuses.add(status);
    if (listHeld case final held?) return held.future;
    if (listResult case final answer?) return Future.value(answer);
    final matching = attendances.where((attendance) => status == null || attendance.status == status);
    return Future.value(Result<List<Attendance>>.success(matching.skip(offset).take(limit).toList()));
  }
}
