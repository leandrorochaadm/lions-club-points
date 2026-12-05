import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';

PushSubscriptionKeys _keys({String endpoint = 'https://push.exemplo.test/a', String p256dh = 'p', String auth = 'a'}) =>
    PushSubscriptionKeys(endpoint: endpoint, p256dh: p256dh, auth: auth);

void main() {
  group('PushSubscriptionKeys', () {
    // REQ-039: two subscriptions with the same data are the same one
    test('should be equal with the same fields', () {
      expect(_keys(), _keys());
      expect(_keys().hashCode, _keys().hashCode);
    });

    // REQ-039: changing any piece of the subscription makes it another one
    test('should differ when any field changes', () {
      expect(_keys(endpoint: 'https://push.exemplo.test/b'), isNot(_keys()));
      expect(_keys(p256dh: 'other'), isNot(_keys()));
      expect(_keys(auth: 'other'), isNot(_keys()));
    });
  });
}
