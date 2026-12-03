import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/models/membership_request_model.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the decisions of the board about membership requests.
class MembershipDecisionRemoteDataSource with RemoteDataSource {
  MembershipDecisionRemoteDataSource(this._client);

  static const String pendingFunction = 'club_membership_requests';
  static const String approveFunction = 'approve_membership_request';
  static const String rejectFunction = 'reject_membership_request';
  static const String requestIdParam = 'p_request_id';

  final SupabaseClient _client;

  Future<List<MembershipRequest>> pending() => run(() async {
    final rows = await _client.rpc<List<dynamic>>(pendingFunction);
    return [for (final row in rows) MembershipRequestModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });

  Future<MembershipDecisionOutcome> approve(String requestId) => _decide(approveFunction, requestId);

  Future<MembershipDecisionOutcome> reject(String requestId) => _decide(rejectFunction, requestId);

  Future<MembershipDecisionOutcome> _decide(String function, String requestId) => run(
    () async => MembershipDecisionOutcome.fromApi(
      await _client.rpc<String>(function, params: {requestIdParam: requestId}),
    ),
  );
}
