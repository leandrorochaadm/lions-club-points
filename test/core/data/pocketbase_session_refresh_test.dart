import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lions_club_points/core/data/pocketbase_client.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

import '../../helpers/fake_pocketbase.dart';
import '../../helpers/fake_session.dart';

void main() {
  FakePocketBase serverReturning(FakePbHandler handler) => FakePocketBase(onRequest: handler);

  void saveUser(FakePocketBase fake, {String? token}) =>
      fake.client.authStore.save(token ?? fakeJwt(), RecordModel.fromJson(userRecord()));

  test('empty store makes no request', () async {
    final fake = serverReturning((_) => FakePocketBase.json({}));
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.calls, isEmpty);
  });

  test('expired token clears the store without a request', () async {
    final fake = serverReturning((_) => FakePocketBase.json({}));
    saveUser(fake, token: fakeJwt(expiresAt: DateTime.now().subtract(const Duration(days: 1))));
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.calls, isEmpty);
    expect(fake.client.authStore.token, isEmpty);
  });

  test('valid users session is refreshed and the store gets the returned record', () async {
    final fake = serverReturning(
      (_) => FakePocketBase.json(authResponse(userRecord(email: '11999990001@clube.invalid'))),
    );
    saveUser(fake);
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.lastCall.method, 'POST');
    expect(fake.lastCall.uri.path, '/api/collections/users/auth-refresh');
    expect(fake.client.authStore.record?.getStringValue('email'), '11999990001@clube.invalid');
  });

  test('superuser session is refreshed on _superusers', () async {
    final fake = serverReturning((_) => FakePocketBase.json(authResponse(superuserRecord())));
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.lastCall.uri.path, '/api/collections/_superusers/auth-refresh');
  });

  test('401 clears the store', () async {
    final fake = serverReturning((_) => FakePocketBase.json(FakePocketBase.errorBody(401), status: 401));
    saveUser(fake);
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.client.authStore.token, isEmpty);
  });

  test('500 keeps the store and does not throw', () async {
    final fake = serverReturning((_) => FakePocketBase.json(FakePocketBase.errorBody(500), status: 500));
    saveUser(fake);
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.client.authStore.token, isNotEmpty);
  });

  test('network error keeps the store and does not throw', () async {
    final fake = serverReturning((_) => throw http.ClientException('offline'));
    saveUser(fake);
    await PocketBaseClient.refreshSession(fake.client);
    expect(fake.client.authStore.token, isNotEmpty);
  });

  test('a response that never arrives times out and keeps the store', () async {
    final never = Completer<http.Response>();
    final fake = serverReturning((_) => never.future);
    saveUser(fake);
    await PocketBaseClient.refreshSession(fake.client, timeout: const Duration(milliseconds: 10));
    expect(fake.client.authStore.token, isNotEmpty);
  });
}
