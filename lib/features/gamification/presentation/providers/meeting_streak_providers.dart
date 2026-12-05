import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/data/datasources/meeting_streak_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/meeting_streak_repository_impl.dart';
import 'package:lions_club_points/features/gamification/domain/entities/meeting_streak.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/meeting_streak_repository.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/get_meeting_streak.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'meeting_streak_providers.g.dart';

@Riverpod(keepAlive: true)
MeetingStreakRemoteDataSource meetingStreakRemoteDataSource(Ref ref) =>
    MeetingStreakRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MeetingStreakRepository meetingStreakRepository(Ref ref) =>
    MeetingStreakRepositoryImpl(ref.watch(meetingStreakRemoteDataSourceProvider));

@riverpod
GetMeetingStreak getMeetingStreak(Ref ref) => GetMeetingStreak(ref.watch(meetingStreakRepositoryProvider));

/// The meeting streak of the signed-in member, counted with today on the club clock.
// REQ-081
@riverpod
Future<MeetingStreak> myMeetingStreak(Ref ref) async {
  final getStreak = ref.watch(getMeetingStreakProvider);
  final today = await ref.watch(memberTodayProvider.future);
  return (await getStreak(today: today)).unwrap();
}
