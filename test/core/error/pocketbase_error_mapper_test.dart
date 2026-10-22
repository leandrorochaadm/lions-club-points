import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../helpers/fake_pocketbase.dart';

ClientException _ex(
  int status, {
  Map<String, dynamic>? data,
  Map<String, dynamic>? body,
  String path = '/api/collections/club/records',
  bool isAbort = false,
}) => ClientException(
  url: Uri.parse('http://pb.test$path'),
  statusCode: status,
  isAbort: isAbort,
  response: body ?? FakePocketBase.errorBody(status, data: data ?? const {}),
);

void main() {
  const notUnique = FakePocketBase.notUnique;

  void expectCause(ClientException e, AppException mapped) {
    expect(mapped.cause, same(e));
  }

  test('an AppException comes back as the same instance', () {
    const original = NotFoundException();
    expect(mapPocketBaseError(original), same(original));
  });

  test('no network and abort are NetworkException', () {
    expect(mapPocketBaseError(_ex(0)), isA<NetworkException>());
    expect(mapPocketBaseError(_ex(0, isAbort: true)), isA<NetworkException>());
  });

  test('duplicate fields', () {
    final cnpj = _ex(400, data: notUnique('cnpj'));
    final mapped = mapPocketBaseError(cnpj);
    expect(mapped, isA<DuplicateException>().having((e) => e.field, 'field', 'cnpj'));
    expectCause(cnpj, mapped);
    expect(mapPocketBaseError(_ex(400, data: notUnique('email'))), isA<AccountTakenException>());
  });

  for (final code in [
    'validation_not_unique',
    'validation_pk_not_unique',
    'validation_invalid_or_existing_id',
  ]) {
    test('duplicate id with $code', () {
      final mapped = mapPocketBaseError(
        _ex(
          400,
          data: {
            'id': {'code': code},
          },
        ),
      );
      expect(mapped, isA<DuplicateException>().having((e) => e.field, 'field', 'id'));
    });
  }

  test('composite index reports the first field', () {
    final mapped = mapPocketBaseError(
      _ex(400, data: {...notUnique('club'), ...notUnique('lions_year')}),
    );
    expect(mapped, isA<DuplicateException>().having((e) => e.field, 'field', 'club'));
  });

  test('other validation is ValidationException', () {
    final mapped = mapPocketBaseError(
      _ex(
        400,
        data: {
          'name': {'code': 'validation_required'},
        },
      ),
    );
    expect(mapped, isA<ValidationException>().having((e) => e.field, 'field', 'name'));
  });

  test('400 without data is a rule denial', () {
    expect(
      mapPocketBaseError(_ex(400, body: {'status': 400, 'message': 'x'})),
      isA<PermissionDeniedException>(),
    );
    expect(mapPocketBaseError(_ex(400)), isA<PermissionDeniedException>());
  });

  test('400 on auth-with-password is a wrong credential', () {
    for (final collection in ['users', '_superusers']) {
      final e = _ex(400, path: '/api/collections/$collection/auth-with-password');
      expect(mapPocketBaseError(e), isA<AuthenticationException>());
    }
  });

  test('plain statuses', () {
    expect(mapPocketBaseError(_ex(401)), isA<AuthenticationException>());
    expect(mapPocketBaseError(_ex(403)), isA<PermissionDeniedException>());
    expect(mapPocketBaseError(_ex(404)), isA<NotFoundException>());
    expect(mapPocketBaseError(_ex(429)), isA<NetworkException>());
    expect(mapPocketBaseError(_ex(500)), isA<UnexpectedException>());
  });

  group('batch', () {
    ClientException batch(Map<String, dynamic> body) => _ex(400, body: body);

    test('unwraps the failed sub-request', () {
      final dup = batch(
        FakePocketBase.batchError(0, FakePocketBase.errorBody(400, data: notUnique('cnpj'))),
      );
      final mapped = mapPocketBaseError(dup);
      expect(mapped, isA<DuplicateException>().having((e) => e.field, 'field', 'cnpj'));
      expectCause(dup, mapped);

      expect(
        mapPocketBaseError(
          batch(
            FakePocketBase.batchError(
              6,
              FakePocketBase.errorBody(
                400,
                data: {
                  'id': {'code': 'validation_not_unique'},
                },
              ),
            ),
          ),
        ),
        isA<DuplicateException>().having((e) => e.field, 'field', 'id'),
      );
      expect(
        mapPocketBaseError(batch(FakePocketBase.batchError(3, FakePocketBase.errorBody(404)))),
        isA<NotFoundException>(),
      );
      expect(
        mapPocketBaseError(batch(FakePocketBase.batchError(1, FakePocketBase.errorBody(400)))),
        isA<PermissionDeniedException>(),
      );
    });

    test('requests as a List gives the same result', () {
      final body = FakePocketBase.errorBody(
        400,
        data: {
          'requests': [
            {'response': FakePocketBase.errorBody(400, data: notUnique('cnpj'))},
          ],
        },
      );
      expect(mapPocketBaseError(batch(body)), isA<DuplicateException>());
    });

    test('lowest numeric index wins', () {
      final body = FakePocketBase.errorBody(
        400,
        data: {
          'requests': {
            '10': {'response': FakePocketBase.errorBody(404)},
            '2': {'response': FakePocketBase.errorBody(400, data: notUnique('cnpj'))},
          },
        },
      );
      expect(mapPocketBaseError(batch(body)), isA<DuplicateException>());
    });

    test('no entry with a response is unexpected', () {
      final body = FakePocketBase.errorBody(
        400,
        data: {
          'requests': {'code': 'validation_length_too_long', 'message': 'x'},
        },
      );
      expect(mapPocketBaseError(batch(body)), isA<UnexpectedException>());
    });
  });

  test('malformed bodies never throw', () {
    expect(
      mapPocketBaseError(_ex(400, body: {'data': <Object?>[]})),
      isA<PermissionDeniedException>(),
    );
    expect(
      mapPocketBaseError(
        _ex(
          400,
          data: {
            'name': {'code': 5},
          },
        ),
      ),
      isA<ValidationException>(),
    );
    expect(
      mapPocketBaseError(_ex(500, body: {'data': 'x', 'status': 'y'})),
      isA<UnexpectedException>(),
    );
  });

  test('transition: other errors go to the Supabase mapper', () {
    expect(
      mapPocketBaseError(const sb.PostgrestException(message: 'denied', code: '42501')),
      isA<PermissionDeniedException>(),
    );
    expect(mapPocketBaseError(StateError('x')), isA<UnexpectedException>());
  });
}
