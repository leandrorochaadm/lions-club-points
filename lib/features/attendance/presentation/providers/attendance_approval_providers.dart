import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/attendance_approval_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_activity_attendances.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/reject_attendance.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'attendance_approval_providers.g.dart';

@Riverpod(keepAlive: true)
AttendanceApprovalRemoteDataSource attendanceApprovalRemoteDataSource(Ref ref) =>
    AttendanceApprovalRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
AttendanceApprovalRepository attendanceApprovalRepository(Ref ref) =>
    AttendanceApprovalRepositoryImpl(ref.watch(attendanceApprovalRemoteDataSourceProvider));

// REQ-044
@riverpod
Future<List<Attendance>> activityAttendances(Ref ref, String activityId) =>
    ref.watch(attendanceApprovalRepositoryProvider).ofActivity(activityId).unwrap();

@riverpod
ApproveAttendance approveAttendance(Ref ref) => ApproveAttendance(ref.watch(attendanceApprovalRepositoryProvider));

@riverpod
ApproveActivityAttendances approveActivityAttendances(Ref ref) =>
    ApproveActivityAttendances(ref.watch(attendanceApprovalRepositoryProvider));

@riverpod
RejectAttendance rejectAttendance(Ref ref) => RejectAttendance(ref.watch(attendanceApprovalRepositoryProvider));
