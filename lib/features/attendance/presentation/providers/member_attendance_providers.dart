import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_attendance_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_my_attendances.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/undo_attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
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

@riverpod
UndoAttendance undoAttendance(Ref ref) => UndoAttendance(ref.watch(memberAttendanceRepositoryProvider));

// REQ-027
@riverpod
ListMyAttendances listMyAttendances(Ref ref) => ListMyAttendances(ref.watch(memberAttendanceRepositoryProvider));

/// First page of the attendances of the signed-in member; a null [status] means every status.
// REQ-027
// REQ-028
@riverpod
Future<AttendancePage> myAttendances(Ref ref, {AttendanceStatus? status}) async =>
    (await ref.watch(listMyAttendancesProvider)(status: status)).unwrap();

/// Today on the clock of the member's club.
// REQ-019
@riverpod
Future<DateTime> memberToday(Ref ref) async {
  final now = ref.watch(nowProvider);
  final access = await ref.watch(myMemberAccessProvider.future);
  return (access?.timeZone ?? ClubTimeZone.saoPaulo).localDateOf(now);
}

/// Clock of the member's club, used to show deadlines.
// REQ-052
@riverpod
Future<ClubTimeZone> memberTimeZone(Ref ref) async =>
    (await ref.watch(myMemberAccessProvider.future))?.timeZone ?? ClubTimeZone.saoPaulo;
