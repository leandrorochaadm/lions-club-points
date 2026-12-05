import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/models/poll_result_entry_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the poll answers of every active member, for the board.
class PollResultRemoteDataSource with RemoteDataSource {
  PollResultRemoteDataSource(this._client);

  static const String resultFunction = 'activity_poll_result';
  static const String activityIdParam = 'p_activity_id';

  final SupabaseClient _client;

  // REQ-067
  Future<List<PollResultEntry>> ofActivity(String activityId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(resultFunction, params: {activityIdParam: activityId});
    return [for (final row in rows) PollResultEntryModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });
}
