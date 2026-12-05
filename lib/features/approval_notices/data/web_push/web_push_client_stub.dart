import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';

/// Web Push outside the web: not supported, never granted and never subscribed.
class WebPushClient {
  WebPushClient();

  static const String serviceWorkerPath = '/push_sw.js';
  static const String serviceWorkerScope = '/push/';

  bool get isSupported => false;

  Future<NotificationPermission> requestPermission() async => NotificationPermission.denied;

  Future<PushSubscriptionKeys> subscribe(String vapidPublicKey) async => throw const UnexpectedException();

  Future<PushSubscriptionKeys?> currentSubscription() async => null;

  Future<void> unsubscribe() async {}
}
