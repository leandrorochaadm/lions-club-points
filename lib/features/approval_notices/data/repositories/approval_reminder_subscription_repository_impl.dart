import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/data/datasources/approval_reminder_subscription_remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/web_push_client.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_save_outcome.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';

class ApprovalReminderSubscriptionRepositoryImpl implements ApprovalReminderSubscriptionRepository {
  const ApprovalReminderSubscriptionRepositoryImpl(this._remote, this._push, {required String vapidPublicKey})
    : _vapidPublicKey = vapidPublicKey;

  final ApprovalReminderSubscriptionRemoteDataSource _remote;
  final WebPushClient _push;
  final String _vapidPublicKey;

  bool get _isAvailable => _vapidPublicKey.isNotEmpty && _push.isSupported;

  @override
  Future<Result<ReminderSubscriptionError?>> enable() async => switch (await guard(_enable)) {
    Success(:final value) => value,
    Failed(:final failure) => Result.failure(failure),
  };

  // REQ-039: the device only stays subscribed when the server keeps its subscription
  Future<Result<ReminderSubscriptionError?>> _enable() async {
    if (!_isAvailable) return const Result.success(ReminderSubscriptionError.unsupported);
    if (await _push.requestPermission() != NotificationPermission.granted) {
      return const Result.success(ReminderSubscriptionError.permissionDenied);
    }

    final keys = await _push.subscribe(_vapidPublicKey);
    switch (await guard(() => _remote.save(keys))) {
      case Success(value: PushSubscriptionSaveOutcome.saved):
        return const Result.success(null);
      case Success(value: PushSubscriptionSaveOutcome.notBoard):
        await _push.unsubscribe();
        return const Result.success(ReminderSubscriptionError.notBoard);
      case Failed(:final failure):
        await _push.unsubscribe();
        return Result.failure(failure);
    }
  }

  // REQ-039: the local subscription goes only after the server removed it
  @override
  Future<Result<void>> disable() => guard(() async {
    if (!_push.isSupported) return;
    final keys = await _push.currentSubscription();
    if (keys == null) return;
    await _remote.delete(keys.endpoint);
    await _push.unsubscribe();
  });

  @override
  Future<Result<bool>> isEnabled() => guard(() async => _isAvailable && await _push.currentSubscription() != null);
}
