import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/models/member_access_model.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the access of the signed-in member.
class MemberAccessRemoteDataSource with RemoteDataSource {
  MemberAccessRemoteDataSource(this._client);

  static const String myAccessFunction = 'my_member_access';

  static const String deleteMineFunction = 'delete_my_member_access';

  static const String memberAccessTable = 'member_access';

  static const String memberIdColumn = 'member_id';

  static const String whatsAppColumn = 'whatsapp';

  final SupabaseClient _client;

  Future<MemberAccess?> mine() => run(() async {
    final rows = await _client.rpc<List<dynamic>>(myAccessFunction);
    if (rows.isEmpty) return null;
    return MemberAccessModel.fromJson(rows.first as Map<String, dynamic>).toEntity();
  });

  // REQ-041: row level security decides who receives the row.
  Future<String?> whatsAppOf(String memberId) => run(() async {
    final row = await _client.from(memberAccessTable).select(whatsAppColumn).eq(memberIdColumn, memberId).maybeSingle();
    return row?[whatsAppColumn] as String?;
  });

  // REQ-033
  Future<MemberAccessDeletionOutcome> deleteMine() =>
      run(() async => MemberAccessDeletionOutcome.fromApi(await _client.rpc<String>(deleteMineFunction)));
}
