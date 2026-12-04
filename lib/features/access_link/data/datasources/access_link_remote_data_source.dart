import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_model.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the access links.
class AccessLinkRemoteDataSource with RemoteDataSource {
  AccessLinkRemoteDataSource(this._client);

  static const String issueFunction = 'issue_access_link';
  static const String memberIdParam = 'p_member_id';
  static const String tokenColumn = 'token';

  final SupabaseClient _client;

  Future<IssuedAccessLink> issue(String memberId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(issueFunction, params: {memberIdParam: memberId});
    final row = rows.isEmpty ? null : rows.first as Map<String, dynamic>;
    final token = row?[tokenColumn];
    if (row == null || token is! String) {
      throw const FormatException('Access link answer without a row or a token');
    }
    return IssuedAccessLink(link: AccessLinkModel.fromJson(row).toEntity(), token: token);
  });
}
