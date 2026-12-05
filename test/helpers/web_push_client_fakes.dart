import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/web_push_client.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';

class FakeWebPushClient implements WebPushClient {
  static const PushSubscriptionKeys deviceKeys = PushSubscriptionKeys(
    endpoint: 'https://push.exemplo.test/a',
    p256dh: 'p256dh-key',
    auth: 'auth-key',
  );

  @override
  bool isSupported = true;

  NotificationPermission permission = NotificationPermission.granted;
  PushSubscriptionKeys? current;
  Object? subscribeError;

  int requestPermissionCalls = 0;
  int subscribeCalls = 0;
  int unsubscribeCalls = 0;
  String? lastVapidKey;

  @override
  Future<NotificationPermission> requestPermission() async {
    requestPermissionCalls++;
    return permission;
  }

  @override
  Future<PushSubscriptionKeys> subscribe(String vapidPublicKey) async {
    subscribeCalls++;
    lastVapidKey = vapidPublicKey;
    final error = subscribeError;
    if (error != null) throw error;
    return current = deviceKeys;
  }

  @override
  Future<PushSubscriptionKeys?> currentSubscription() async => current;

  @override
  Future<void> unsubscribe() async {
    unsubscribeCalls++;
    current = null;
  }
}
