import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/models/member_activity_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the meetings of the signed-in member's streak.
class MeetingStreakRemoteDataSource with RemoteDataSource {
  MeetingStreakRemoteDataSource(this._client);

  static const String streakActivitiesFunction = 'my_streak_activities';

  final SupabaseClient _client;

  /// The rows have the shape of `member_activities()` without the poll, so they reuse its model.
  // REQ-081
  Future<List<MemberActivity>> streakActivities() => run(() async {
    final rows = await _client.rpc<List<dynamic>>(streakActivitiesFunction);
    return [for (final row in rows) MemberActivityModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });
}
