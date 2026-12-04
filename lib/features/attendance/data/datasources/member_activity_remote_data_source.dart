import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/models/member_activity_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the activities of the signed-in member.
class MemberActivityRemoteDataSource with RemoteDataSource {
  MemberActivityRemoteDataSource(this._client);

  static const String listFunction = 'member_activities';

  final SupabaseClient _client;

  // REQ-018
  Future<List<MemberActivity>> list() => run(() async {
    final rows = await _client.rpc<List<dynamic>>(listFunction);
    return [for (final row in rows) MemberActivityModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });
}
