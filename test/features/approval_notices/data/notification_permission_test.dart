import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';

void main() {
  group('NotificationPermission', () {
    // REQ-039: the permission texts of the browser are read from and written as the browser spelling
    test('should convert the browser values both ways', () {
      expect(NotificationPermission.fromApi('granted'), NotificationPermission.granted);
      expect(NotificationPermission.fromApi('denied'), NotificationPermission.denied);
      expect(NotificationPermission.fromApi('default'), NotificationPermission.prompt);
      expect(NotificationPermission.granted.apiValue, 'granted');
      expect(NotificationPermission.denied.apiValue, 'denied');
      expect(NotificationPermission.prompt.apiValue, 'default');
    });

    // REQ-039: an unknown permission never counts as granted
    test('should read an unknown value as prompt', () {
      expect(NotificationPermission.fromApi('whatever'), NotificationPermission.prompt);
      expect(NotificationPermission.fromApi(''), NotificationPermission.prompt);
    });
  });
}
