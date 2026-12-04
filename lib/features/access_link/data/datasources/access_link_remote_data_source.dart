import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_history_entry_model.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_model.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the access links.
class AccessLinkRemoteDataSource with RemoteDataSource {
  AccessLinkRemoteDataSource(this._client);

  static const String issueFunction = 'issue_access_link';
  static const String memberIdParam = 'p_member_id';
  static const String adminIssueFunction = 'admin_issue_access_link';
  static const String clubIdParam = 'p_club_id';
  static const String tokenColumn = 'token';
  static const String redeemFunction = 'redeem_access_link';
  static const String tokenParam = 'p_token';
  static const String whatsAppParam = 'p_whatsapp';
  static const String passwordParam = 'p_password';
  static const String revokeFunction = 'revoke_access_link';
  static const String linkIdParam = 'p_link_id';
  static const String previewFunction = 'access_link_preview';
  static const String historyFunction = 'member_access_links';
  static const String removeAccessFunction = 'remove_member_access';

  final SupabaseClient _client;

  Future<IssuedAccessLink> issue(String memberId) => run(() => _issue(issueFunction, {memberIdParam: memberId}));

  // REQ-072
  Future<IssuedAccessLink> adminIssue({required String clubId, required String memberId}) =>
      run(() => _issue(adminIssueFunction, {clubIdParam: clubId, memberIdParam: memberId}));

  Future<IssuedAccessLink> _issue(String function, Map<String, dynamic> params) async {
    final rows = await _client.rpc<List<dynamic>>(function, params: params);
    final row = rows.isEmpty ? null : rows.first as Map<String, dynamic>;
    final token = row?[tokenColumn];
    if (row == null || token is! String) {
      throw const FormatException('Access link answer without a row or a token');
    }
    return IssuedAccessLink(link: AccessLinkModel.fromJson(row).toEntity(), token: token);
  }

  Future<AccessLinkRevokeOutcome> revoke(String linkId) => run(
    () async => AccessLinkRevokeOutcome.fromApi(
      await _client.rpc<String>(revokeFunction, params: {linkIdParam: linkId}),
    ),
  );

  Future<List<AccessLinkHistoryEntry>> history(String memberId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(historyFunction, params: {memberIdParam: memberId});
    return [for (final row in rows) AccessLinkHistoryEntryModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });

  Future<AccessRemovalOutcome> removeAccess(String linkId) => run(
    () async => AccessRemovalOutcome.fromApi(
      await _client.rpc<String>(removeAccessFunction, params: {linkIdParam: linkId}),
    ),
  );

  Future<AccessLinkStatus?> preview(String token) => run(() async {
    final status = await _client.rpc<String?>(previewFunction, params: {tokenParam: token});
    return status == null ? null : AccessLinkStatus.fromApi(status);
  });

  Future<AccessLinkRedeemOutcome> redeem({required String token, required String whatsApp, required String password}) =>
      run(
        () async => AccessLinkRedeemOutcome.fromApi(
          await _client.rpc<String>(
            redeemFunction,
            params: {tokenParam: token, whatsAppParam: whatsApp, passwordParam: password},
          ),
        ),
      );
}
