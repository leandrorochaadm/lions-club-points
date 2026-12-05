import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_result_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/get_poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/mark_poll_response.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'poll_result_providers.g.dart';

@Riverpod(keepAlive: true)
PollResultRemoteDataSource pollResultRemoteDataSource(Ref ref) =>
    PollResultRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
PollResultRepository pollResultRepository(Ref ref) =>
    PollResultRepositoryImpl(ref.watch(pollResultRemoteDataSourceProvider));

// REQ-067
@riverpod
GetPollResult getPollResult(Ref ref) => GetPollResult(ref.watch(pollResultRepositoryProvider));

// REQ-069
@riverpod
MarkPollResponse markPollResponse(Ref ref) => MarkPollResponse(ref.watch(pollResultRepositoryProvider));

/// Answers of every active member to the poll of the activity, for the board.
// REQ-067
@riverpod
Future<PollResult> pollResult(Ref ref, String activityId) async {
  final activity = await ref.watch(activityByIdProvider(activityId).future);
  return (await ref.watch(getPollResultProvider)(activity)).unwrap();
}
