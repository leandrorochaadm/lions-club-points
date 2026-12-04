import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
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

  /// How many times [ofActivity] was called.
  int ofActivityCalls = 0;

  /// The activity ids received by [ofActivity].
  List<String> ofActivityIds = [];

  /// The attendances answered by [ofActivity].
  List<Attendance> activityAttendances = [];

  /// The answer of [ofActivity]; null means a success with [activityAttendances].
  Result<List<Attendance>>? ofActivityResult;

  /// When set, [ofActivity] only answers once it completes.
  Completer<Result<List<Attendance>>>? ofActivityHeld;

  @override
  Future<Result<List<Attendance>>> ofActivity(String activityId) {
    ofActivityCalls++;
    ofActivityIds.add(activityId);
    if (ofActivityHeld case final held?) return held.future;
    return Future.value(ofActivityResult ?? Result<List<Attendance>>.success(activityAttendances));
  }

  /// How many times [approve] was called.
  int approveCalls = 0;

  /// The attendance ids received by [approve].
  List<String> approvedIds = [];

  /// The answer of [approve]; null means a success without refusal.
  Result<AttendanceApprovalError?>? approveResult;

  /// When set, [approve] only answers once it completes.
  Completer<Result<AttendanceApprovalError?>>? approveHeld;

  /// How many times [approveAllOf] was called.
  int approveAllCalls = 0;

  /// The activity ids received by [approveAllOf].
  List<String> approvedActivityIds = [];

  /// The answer of [approveAllOf]; null means a success.
  Result<void>? approveAllResult;

  /// When set, [approveAllOf] only answers once it completes.
  Completer<Result<void>>? approveAllHeld;

  /// How many times [reject] was called.
  int rejectCalls = 0;

  /// The attendance ids received by [reject].
  List<String> rejectedIds = [];

  /// The answer of [reject]; null means a success without refusal.
  Result<AttendanceApprovalError?>? rejectResult;

  /// When set, [reject] only answers once it completes.
  Completer<Result<AttendanceApprovalError?>>? rejectHeld;

  @override
  Future<Result<AttendanceApprovalError?>> reject(String attendanceId) {
    rejectCalls++;
    rejectedIds.add(attendanceId);
    if (rejectHeld case final held?) return held.future;
    return Future.value(rejectResult ?? const Result<AttendanceApprovalError?>.success(null));
  }

  @override
  Future<Result<AttendanceApprovalError?>> approve(String attendanceId) {
    approveCalls++;
    approvedIds.add(attendanceId);
    if (approveHeld case final held?) return held.future;
    return Future.value(approveResult ?? const Result<AttendanceApprovalError?>.success(null));
  }

  @override
  Future<Result<void>> approveAllOf(String activityId) {
    approveAllCalls++;
    approvedActivityIds.add(activityId);
    if (approveAllHeld case final held?) return held.future;
    return Future.value(approveAllResult ?? const Result<void>.success(null));
  }
}
