import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/vapid_key.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';
import 'package:web/web.dart' as web;

/// Web Push of the browser, with a service worker of its own. Every browser error becomes an [UnexpectedException].
class WebPushClient {
  WebPushClient();

  static const String serviceWorkerPath = '/push_sw.js';
  static const String serviceWorkerScope = '/push/';

  static const String _serviceWorkerProperty = 'serviceWorker';
  static const String _pushManagerProperty = 'PushManager';
  static const String _notificationProperty = 'Notification';
  static const String _stateChangeEvent = 'statechange';
  static const String _activatedState = 'activated';
  static const String _redundantState = 'redundant';
  static const String _p256dhKey = 'p256dh';
  static const String _authKey = 'auth';

  bool get isSupported =>
      (web.window.navigator as JSObject).has(_serviceWorkerProperty) &&
      globalContext.has(_pushManagerProperty) &&
      globalContext.has(_notificationProperty);

  Future<NotificationPermission> requestPermission() => _guardJs(() async {
    final answer = await web.Notification.requestPermission().toDart;
    return NotificationPermission.fromApi(answer.toDart);
  });

  Future<PushSubscriptionKeys> subscribe(String vapidPublicKey) => _guardJs(() async {
    final registration = await web.window.navigator.serviceWorker
        .register(serviceWorkerPath.toJS, web.RegistrationOptions(scope: serviceWorkerScope))
        .toDart;
    await _waitUntilActive(registration);
    final subscription = await registration.pushManager
        .subscribe(
          web.PushSubscriptionOptionsInit(
            userVisibleOnly: true,
            applicationServerKey: vapidKeyBytes(vapidPublicKey).toJS,
          ),
        )
        .toDart;
    return _keysOf(subscription);
  });

  Future<PushSubscriptionKeys?> currentSubscription() => _guardJs(() async {
    final subscription = await _subscription();
    return subscription == null ? null : _keysOf(subscription);
  });

  Future<void> unsubscribe() => _guardJs(() async {
    final subscription = await _subscription();
    await subscription?.unsubscribe().toDart;
  });

  Future<web.PushSubscription?> _subscription() async {
    final registration = await web.window.navigator.serviceWorker.getRegistration(serviceWorkerScope).toDart;
    return await registration?.pushManager.getSubscription().toDart;
  }

  // Subscribing fails while the service worker of a new registration is not active yet.
  Future<void> _waitUntilActive(web.ServiceWorkerRegistration registration) async {
    if (registration.active != null) return;
    final worker = registration.installing ?? registration.waiting;
    if (worker == null) throw const UnexpectedException();

    final activated = Completer<void>();
    void check() {
      if (activated.isCompleted) return;
      if (worker.state == _activatedState) activated.complete();
      if (worker.state == _redundantState) activated.completeError(const UnexpectedException());
    }

    final listener = ((web.Event _) => check()).toJS;
    worker.addEventListener(_stateChangeEvent, listener);
    try {
      check();
      await activated.future;
    } finally {
      worker.removeEventListener(_stateChangeEvent, listener);
    }
  }

  PushSubscriptionKeys _keysOf(web.PushSubscription subscription) => PushSubscriptionKeys(
    endpoint: subscription.endpoint,
    p256dh: _encodedKey(subscription, _p256dhKey),
    auth: _encodedKey(subscription, _authKey),
  );

  String _encodedKey(web.PushSubscription subscription, String name) {
    final key = subscription.getKey(name);
    if (key == null) throw const UnexpectedException();
    return base64Url.encode(key.toDart.asUint8List()).replaceAll('=', '');
  }

  Future<T> _guardJs<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppException {
      rethrow;
    } catch (error) {
      throw UnexpectedException(cause: error);
    }
  }
}
