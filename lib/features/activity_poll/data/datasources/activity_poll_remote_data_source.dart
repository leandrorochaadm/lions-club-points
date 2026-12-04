import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/models/activity_poll_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the activity polls.
class ActivityPollRemoteDataSource with RemoteDataSource {
  ActivityPollRemoteDataSource(this._client);

  static const String table = 'activity_poll';
  static const String columns = 'id, activity_id, deadline';
  static const String clubIdColumn = 'club_id';
  static const String activityIdColumn = 'activity_id';
  static const String deadlineColumn = 'deadline';

  final SupabaseClient _client;

  // REQ-058
  Future<ActivityPoll> create({required String clubId, required String activityId, required DateTime deadline}) =>
      run(() async {
        final row = await _client
            .from(table)
            .insert({
              clubIdColumn: clubId,
              activityIdColumn: activityId,
              deadlineColumn: deadline.toUtc().toIso8601String(),
            })
            .select(columns)
            .single();
        return ActivityPollModel.fromJson(row).toEntity();
      });
}
