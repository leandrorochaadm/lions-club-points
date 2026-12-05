import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_response_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_response_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_response_repository.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/answer_activity_poll.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'poll_response_providers.g.dart';

@Riverpod(keepAlive: true)
PollResponseRemoteDataSource pollResponseRemoteDataSource(Ref ref) =>
    PollResponseRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
PollResponseRepository pollResponseRepository(Ref ref) =>
    PollResponseRepositoryImpl(ref.watch(pollResponseRemoteDataSourceProvider));

// REQ-062
@riverpod
AnswerActivityPoll answerActivityPoll(Ref ref) => AnswerActivityPoll(ref.watch(pollResponseRepositoryProvider));

/// Saved answer of the signed-in member to the poll of the activity; null before answering.
// REQ-062
@riverpod
Future<PollResponse?> myPollResponse(Ref ref, String activityId) async =>
    (await ref.watch(pollResponseRepositoryProvider).mine(activityId)).unwrap();
