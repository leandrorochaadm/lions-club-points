import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/data/datasources/approval_reminder_subscription_remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/data/repositories/approval_reminder_subscription_repository_impl.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/notification_permission.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_save_outcome.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/web_push_client_fakes.dart';

class _MockDataSource extends Mock implements ApprovalReminderSubscriptionRemoteDataSource {}

const _vapidKey = 'vapid-public-key';
const _keys = FakeWebPushClient.deviceKeys;

void main() {
  setUpAll(() => registerFallbackValue(_keys));

  late _MockDataSource remote;
  late FakeWebPushClient push;

  ApprovalReminderSubscriptionRepositoryImpl repository({String vapidPublicKey = _vapidKey}) =>
      ApprovalReminderSubscriptionRepositoryImpl(remote, push, vapidPublicKey: vapidPublicKey);

  setUp(() {
    remote = _MockDataSource();
    push = FakeWebPushClient();
    when(() => remote.save(any())).thenAnswer((_) async => PushSubscriptionSaveOutcome.saved);
    when(() => remote.delete(any())).thenAnswer((_) async {});
  });

  group('enable', () {
    // REQ-039: the president allows notifications: the device is subscribed and saved on the server
    test('should save the subscription when permission is granted', () async {
      final result = await repository().enable();

      expect(result, const Success<ReminderSubscriptionError?>(null));
      expect(push.requestPermissionCalls, 1);
      expect(push.subscribeCalls, 1);
      expect(push.lastVapidKey, _vapidKey);
      expect(push.unsubscribeCalls, 0);
      expect(push.current, _keys);
      verify(() => remote.save(_keys)).called(1);
    });

    // REQ-039: a build without the public key cannot send reminders: no permission is asked
    test('should answer unsupported when the key is empty', () async {
      final result = await repository(vapidPublicKey: '').enable();

      expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.unsupported));
      expect(push.requestPermissionCalls, 0);
      expect(push.subscribeCalls, 0);
      verifyNever(() => remote.save(any()));
    });

    // REQ-039: a browser without Web Push: no permission is asked
    test('should answer unsupported when push is not supported', () async {
      push.isSupported = false;

      final result = await repository().enable();

      expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.unsupported));
      expect(push.requestPermissionCalls, 0);
      expect(push.subscribeCalls, 0);
      verifyNever(() => remote.save(any()));
    });

    for (final (name, permission) in [
      ('should answer permissionDenied when permission is denied', NotificationPermission.denied),
      ('should answer permissionDenied when the prompt is dismissed', NotificationPermission.prompt),
    ]) {
      // REQ-039: permission denied or the prompt closed: the device is not subscribed
      test(name, () async {
        push.permission = permission;

        final result = await repository().enable();

        expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.permissionDenied));
        expect(push.requestPermissionCalls, 1);
        expect(push.subscribeCalls, 0);
        verifyNever(() => remote.save(any()));
      });
    }

    // REQ-039: a member asks for the reminder: the server answers not_board and the device is unsubscribed
    test('should unsubscribe and answer notBoard', () async {
      when(() => remote.save(any())).thenAnswer((_) async => PushSubscriptionSaveOutcome.notBoard);

      final result = await repository().enable();

      expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.notBoard));
      expect(push.unsubscribeCalls, 1);
      expect(push.current, isNull);
    });

    // REQ-039: without internet or with a server error the device does not stay subscribed
    test('should unsubscribe and fail when saving fails', () async {
      for (final (exception, failure) in <(AppException, Failure)>[
        (const NetworkException(), const NetworkFailure()),
        (const UnexpectedException(), const UnexpectedFailure()),
      ]) {
        push = FakeWebPushClient();
        when(() => remote.save(any())).thenAnswer((_) async => throw exception);

        final result = await repository().enable();

        expect(result, Failed<ReminderSubscriptionError?>(failure));
        expect(push.unsubscribeCalls, 1);
        expect(push.current, isNull);
      }
    });

    // REQ-039: the browser fails to subscribe: failure, and nothing is saved
    test('should fail without saving when subscribe throws', () async {
      push.subscribeError = const UnexpectedException();

      final result = await repository().enable();

      expect(result, const Failed<ReminderSubscriptionError?>(UnexpectedFailure()));
      verifyNever(() => remote.save(any()));
    });
  });

  group('disable', () {
    // REQ-039: turning the reminder off removes it on the server and then on the device
    test('should delete on the server then unsubscribe', () async {
      push.current = _keys;
      var unsubscribedBeforeDelete = -1;
      when(() => remote.delete(any())).thenAnswer((_) async => unsubscribedBeforeDelete = push.unsubscribeCalls);

      final result = await repository().disable();

      expect(result.isSuccess, isTrue);
      verify(() => remote.delete(_keys.endpoint)).called(1);
      expect(unsubscribedBeforeDelete, 0);
      expect(push.unsubscribeCalls, 1);
      expect(push.current, isNull);
    });

    // REQ-039: without a subscription or without support the server is not called
    test('should do nothing when there is no subscription', () async {
      expect((await repository().disable()).isSuccess, isTrue);

      push
        ..current = _keys
        ..isSupported = false;

      expect((await repository().disable()).isSuccess, isTrue);
      verifyNever(() => remote.delete(any()));
      expect(push.unsubscribeCalls, 0);
    });

    // REQ-039: without internet the subscription stays on the device
    test('should keep the local subscription when delete fails', () async {
      push.current = _keys;
      when(() => remote.delete(any())).thenAnswer((_) async => throw const NetworkException());

      final result = await repository().disable();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(push.unsubscribeCalls, 0);
      expect(push.current, _keys);
    });
  });

  group('isEnabled', () {
    // REQ-039: with the key, support and a subscription the reminder is on
    test('should be true with a subscription', () async {
      push.current = _keys;

      expect(await repository().isEnabled(), const Success(true));
    });

    // REQ-039: without a subscription the reminder is off
    test('should be false without a subscription', () async {
      expect(await repository().isEnabled(), const Success(false));
    });

    // REQ-039: without the public key the reminder is off
    test('should be false when the key is empty', () async {
      push.current = _keys;

      expect(await repository(vapidPublicKey: '').isEnabled(), const Success(false));
    });

    // REQ-039: without Web Push the reminder is off
    test('should be false when push is not supported', () async {
      push
        ..current = _keys
        ..isSupported = false;

      expect(await repository().isEnabled(), const Success(false));
    });
  });
}
