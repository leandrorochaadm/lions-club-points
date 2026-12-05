import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_save_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the push subscription of the current device.
class ApprovalReminderSubscriptionRemoteDataSource with RemoteDataSource {
  ApprovalReminderSubscriptionRemoteDataSource(this._client);

  static const String saveFunction = 'save_my_push_subscription';
  static const String deleteFunction = 'delete_my_push_subscription';
  static const String endpointParam = 'p_endpoint';
  static const String p256dhParam = 'p_p256dh';
  static const String authParam = 'p_auth';

  final SupabaseClient _client;

  Future<PushSubscriptionSaveOutcome> save(PushSubscriptionKeys keys) => run(
    () async => PushSubscriptionSaveOutcome.fromApi(
      await _client.rpc<String>(
        saveFunction,
        params: {endpointParam: keys.endpoint, p256dhParam: keys.p256dh, authParam: keys.auth},
      ),
    ),
  );

  Future<void> delete(String endpoint) =>
      run(() => _client.rpc<void>(deleteFunction, params: {endpointParam: endpoint}));
}
