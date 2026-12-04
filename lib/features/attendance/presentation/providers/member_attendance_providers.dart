import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_attendance_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'member_attendance_providers.g.dart';

@Riverpod(keepAlive: true)
MemberAttendanceRemoteDataSource memberAttendanceRemoteDataSource(Ref ref) =>
    MemberAttendanceRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MemberAttendanceRepository memberAttendanceRepository(Ref ref) =>
    MemberAttendanceRepositoryImpl(ref.watch(memberAttendanceRemoteDataSourceProvider));

@riverpod
MarkAttendance markAttendance(Ref ref) => MarkAttendance(ref.watch(memberAttendanceRepositoryProvider));
