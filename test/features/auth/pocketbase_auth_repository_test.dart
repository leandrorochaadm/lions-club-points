import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/data/pocketbase_auth_repository.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

import '../../helpers/fake_pocketbase.dart';
import '../../helpers/fake_session.dart';

const _authPath = '/api/collections/users/auth-with-password';

Failure? _failure(Result<void> result) => result.failureOrNull;

void main() {
  late FakePocketBase fake;
  late PocketBaseAuthRepository repository;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    repository = PocketBaseAuthRepository(() => fake.client);
  }

  void signInAs(Map<String, dynamic> record) => fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(record));

  group('signInWithPassword', () {
    test('dirigente: uses users with the technical e-mail', () async {
      build((_) => FakePocketBase.json(authResponse(userRecord())));
      final result = await repository.signInWithPassword(username: '(69) 99999-0001', password: 'segredo');

      expect(result, isA<Success<void>>());
      expect(fake.calls, hasLength(1));
      expect(fake.lastCall.method, 'POST');
      expect(fake.lastCall.uri.path, _authPath);
      expect((fake.lastCall.body as Map)['identity'], '69999990001@clube.invalid');
      expect(repository.currentSession, isNotNull);
      expect(repository.currentUserId, 'u1');
      expect(repository.currentLogin, '69999990001');
      expect(repository.isAdmin, isFalse);
    });

    test('administrator: uses _superusers with the typed e-mail', () async {
      build((_) => FakePocketBase.json(authResponse(superuserRecord())));
      await repository.signInWithPassword(username: 'admin@exemplo.com', password: 'segredo');

      expect(fake.lastCall.uri.path, '/api/collections/_superusers/auth-with-password');
      expect((fake.lastCall.body as Map)['identity'], 'admin@exemplo.com');
      expect(repository.isAdmin, isTrue);
      expect(repository.mustChangePassword, isFalse);
    });

    test('an @clube.invalid login goes to users', () async {
      build((_) => FakePocketBase.json(authResponse(userRecord())));
      await repository.signInWithPassword(username: 'x@clube.invalid', password: 'segredo');
      expect(fake.lastCall.uri.path, _authPath);
    });

    test('isSuperuserLogin', () {
      expect(PocketBaseAuthRepository.isSuperuserLogin('a@b.com'), isTrue);
      expect(PocketBaseAuthRepository.isSuperuserLogin('1@clube.invalid'), isFalse);
      expect(PocketBaseAuthRepository.isSuperuserLogin('1@CLUBE.INVALID'), isFalse);
      expect(PocketBaseAuthRepository.isSuperuserLogin('69999990001'), isFalse);
    });

    test('400 becomes AuthFailure', () async {
      build((_) => FakePocketBase.json(FakePocketBase.errorBody(400), status: 400));
      final result = await repository.signInWithPassword(username: '69999990001', password: 'errada');
      expect(_failure(result), isA<AuthFailure>());
    });

    test('network error becomes NetworkFailure', () async {
      build((_) => throw http.ClientException('offline'));
      final result = await repository.signInWithPassword(username: '69999990001', password: 'x');
      expect(_failure(result), isA<NetworkFailure>());
    });
  });

  group('signUpWithPassword', () {
    test('creates the user and then signs in', () async {
      build((call) {
        if (call.uri.path.endsWith('/records')) return FakePocketBase.json(userRecord());
        return FakePocketBase.json(authResponse(userRecord()));
      });
      final result = await repository.signUpWithPassword(username: '(69) 99999-0001', password: 'segredo');

      expect(result, isA<Success<void>>());
      expect(fake.calls, hasLength(2));
      expect(fake.calls[0].method, 'POST');
      expect(fake.calls[0].uri.path, '/api/collections/users/records');
      expect(fake.calls[0].body, {
        'email': '69999990001@clube.invalid',
        'emailVisibility': true,
        'password': 'segredo',
        'passwordConfirm': 'segredo',
        'must_change_password': false,
        'saw_officer_notice': false,
      });
      expect(fake.calls[1].uri.path, _authPath);
      expect(repository.currentSession, isNotNull);
    });

    test('duplicate e-mail becomes AccountTaken with one request', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('email')),
          status: 400,
        ),
      );
      final result = await repository.signUpWithPassword(username: '69999990001', password: 'segredo');
      expect(_failure(result), isA<AccountTaken>());
      expect(fake.calls, hasLength(1));
    });
  });

  group('account flags', () {
    setUp(() => build((_) => FakePocketBase.json({})));

    test('mustChangePassword follows the record', () {
      signInAs(userRecord(mustChangePassword: true));
      expect(repository.mustChangePassword, isTrue);
      signInAs(userRecord());
      expect(repository.mustChangePassword, isFalse);
    });

    test('sawOfficerNotice follows the record, false when absent', () {
      signInAs(userRecord(sawOfficerNotice: true));
      expect(repository.sawOfficerNotice, isTrue);
      signInAs({...userRecord()}..remove('saw_officer_notice'));
      expect(repository.sawOfficerNotice, isFalse);
    });
  });

  group('changeOwnPassword', () {
    test('updates with oldPassword and signs in again with the new one', () async {
      build((call) {
        if (call.method == 'PATCH') return FakePocketBase.json(userRecord());
        return FakePocketBase.json(authResponse(userRecord()));
      });
      signInAs(userRecord(mustChangePassword: true));

      final result = await repository.changeOwnPassword('nova-senha');

      expect(result, isA<Success<void>>());
      expect(fake.calls[0].method, 'PATCH');
      expect(fake.calls[0].uri.path, '/api/collections/users/records/u1');
      final body = fake.calls[0].body as Map;
      expect(body['oldPassword'], '69999990001');
      expect(body['password'], 'nova-senha');
      expect(body['passwordConfirm'], 'nova-senha');
      expect(body['must_change_password'], false);
      expect(fake.calls[1].uri.path, _authPath);
      expect((fake.calls[1].body as Map)['password'], 'nova-senha');
      expect(repository.mustChangePassword, isFalse);
    });

    test('wrong oldPassword becomes ValidationFailure with no second request', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.errorBody(
            400,
            data: {
              'oldPassword': {'code': 'validation_invalid_old_password', 'message': 'x'},
            },
          ),
          status: 400,
        ),
      );
      signInAs(userRecord(mustChangePassword: true));
      final result = await repository.changeOwnPassword('nova-senha');
      expect(_failure(result), isA<ValidationFailure>());
      expect(fake.calls, hasLength(1));
    });

    test('without a session it fails with no request', () async {
      build((_) => FakePocketBase.json({}));
      final result = await repository.changeOwnPassword('nova-senha');
      expect(_failure(result), isA<AuthFailure>());
      expect(fake.calls, isEmpty);
    });

    test('failed re-login clears the session and returns the failure', () async {
      build((call) {
        if (call.method == 'PATCH') return FakePocketBase.json(userRecord());
        throw http.ClientException('offline');
      });
      signInAs(userRecord(mustChangePassword: true));
      final result = await repository.changeOwnPassword('nova-senha');
      expect(_failure(result), isA<NetworkFailure>());
      expect(repository.currentSession, isNull);
    });
  });

  group('markOfficerNoticeSeen', () {
    test('patches only the flag and updates the stored record', () async {
      build((_) => FakePocketBase.json(userRecord(sawOfficerNotice: true)));
      signInAs(userRecord());
      final result = await repository.markOfficerNoticeSeen();

      expect(result, isA<Success<void>>());
      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.body, {'saw_officer_notice': true});
      expect(repository.sawOfficerNotice, isTrue);
    });

    test('superuser succeeds with no request', () async {
      build((_) => FakePocketBase.json({}));
      signInAs(superuserRecord());
      final result = await repository.markOfficerNoticeSeen();
      expect(result, isA<Success<void>>());
      expect(fake.calls, isEmpty);
    });

    test('400 becomes a typed failure', () async {
      build((_) => FakePocketBase.json(FakePocketBase.errorBody(400), status: 400));
      signInAs(userRecord());
      final result = await repository.markOfficerNoticeSeen();
      expect(_failure(result), isA<Failure>());
    });
  });

  group('signOut and changes', () {
    test('signOut clears the session and emits', () async {
      build((_) => FakePocketBase.json({}));
      signInAs(userRecord());
      var emitted = 0;
      final sub = repository.changes.listen((_) => emitted++);
      addTearDown(sub.cancel);

      final result = await repository.signOut();
      await pumpEventQueue();

      expect(result, isA<Success<void>>());
      expect(repository.currentSession, isNull);
      expect(emitted, 1);
    });

    test('signOut succeeds even when the client cannot be resolved', () async {
      final broken = PocketBaseAuthRepository(() => throw StateError('sem cliente'));
      expect(await broken.signOut(), isA<Success<void>>());
    });

    test('changes reaches two listeners at once', () async {
      build((_) => FakePocketBase.json(authResponse(userRecord())));
      var a = 0;
      var b = 0;
      final subA = repository.changes.listen((_) => a++);
      final subB = repository.changes.listen((_) => b++);
      addTearDown(subA.cancel);
      addTearDown(subB.cancel);

      await repository.signInWithPassword(username: '69999990001', password: 'x');
      await repository.signOut();
      await pumpEventQueue();

      expect(a, 2);
      expect(b, 2);
    });
  });

  test('emailFor keeps only the digits', () {
    expect(AuthRepository.emailFor('(69) 99999-0002'), '69999990002@clube.invalid');
  });
}
