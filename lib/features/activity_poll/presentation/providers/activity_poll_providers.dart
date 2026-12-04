import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/activity_poll_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/activity_poll_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/reschedule_activity_with_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/save_activity_with_poll.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'activity_poll_providers.g.dart';

@Riverpod(keepAlive: true)
ActivityPollRemoteDataSource activityPollRemoteDataSource(Ref ref) =>
    ActivityPollRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
ActivityPollRepository activityPollRepository(Ref ref) =>
    ActivityPollRepositoryImpl(ref.watch(activityPollRemoteDataSourceProvider));

@riverpod
SaveActivityWithPoll saveActivityWithPoll(Ref ref) =>
    SaveActivityWithPoll(ref.watch(saveActivityProvider), ref.watch(activityPollRepositoryProvider));

/// Null means the activity has no poll.
// REQ-059
@riverpod
Future<ActivityPoll?> activityPoll(Ref ref, String activityId) async =>
    (await ref.watch(activityPollRepositoryProvider).ofActivity(activityId)).unwrap();

@riverpod
RescheduleActivityWithPoll rescheduleActivityWithPoll(Ref ref) =>
    RescheduleActivityWithPoll(ref.watch(saveActivityProvider), ref.watch(activityPollRepositoryProvider));
