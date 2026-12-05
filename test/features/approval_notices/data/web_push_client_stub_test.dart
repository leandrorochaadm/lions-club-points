import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/web_push_client.dart';

void main() {
  group('WebPushClient outside the web', () {
    // REQ-039: outside the web there is no reminder: nothing is supported, granted or subscribed
    test('should be unsupported and without subscription', () async {
      final client = WebPushClient();

      expect(client.isSupported, isFalse);
      expect(await client.requestPermission(), NotificationPermission.denied);
      expect(await client.currentSubscription(), isNull);
      await expectLater(client.unsubscribe(), completes);
      await expectLater(client.subscribe('key'), throwsA(isA<UnexpectedException>()));
    });

    // REQ-039: the reminder has its own service worker, with its own scope
    test('should point to the reminder service worker', () {
      expect(WebPushClient.serviceWorkerPath, '/push_sw.js');
      expect(WebPushClient.serviceWorkerScope, '/push/');
    });
  });
}
