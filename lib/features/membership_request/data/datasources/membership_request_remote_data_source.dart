import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the membership requests.
class MembershipRequestRemoteDataSource with RemoteDataSource {
  MembershipRequestRemoteDataSource(this._client);

  static const String submitFunction = 'submit_membership_request';
  static const String signInStatusFunction = 'membership_request_sign_in_status';
  static const String clubIdParam = 'p_club_id';
  static const String fullNameParam = 'p_full_name';
  static const String whatsAppParam = 'p_whatsapp';
  static const String passwordParam = 'p_password';

  final SupabaseClient _client;

  Future<MembershipRequestOutcome> submit({
    required String clubId,
    required String fullName,
    required String whatsApp,
    required String password,
  }) => run(
    () async => MembershipRequestOutcome.fromApi(
      await _client.rpc<String>(
        submitFunction,
        params: {clubIdParam: clubId, fullNameParam: fullName, whatsAppParam: whatsApp, passwordParam: password},
      ),
    ),
  );

  Future<MembershipRequestStatus?> signInStatus({required String whatsApp, required String password}) => run(() async {
    final status = await _client.rpc<String?>(
      signInStatusFunction,
      params: {whatsAppParam: whatsApp, passwordParam: password},
    );
    return status == null ? null : MembershipRequestStatus.fromApi(status);
  });
}
