import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart' as hooks;
import 'package:pocketbase/pocketbase.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../helpers/fake_pocketbase.dart';

class _Source with RemoteDataSource {}

void main() {
  late List<({Object error, StackTrace stack})> reported;

  setUp(() {
    reported = [];
    hooks.reportUnexpected = (error, stack) => reported.add((error: error, stack: stack));
  });

  tearDown(() => hooks.reportUnexpected = null);

  group('RemoteDataSource.run — where Sentry is fed from', () {
    test('the raw SDK error reaches the hook, **with a stack**', () async {
      // The stack is the whole point: Sentry groups by it, and reporting from
      // `guard()` — which catches without one — would collapse every
      // unexpected failure of the app into a single issue with no line of code.
      await expectLater(
        _Source().run<void>(() => throw StateError('driver blew up')),
        throwsA(isA<UnexpectedException>()),
      );

      expect(reported, hasLength(1));
      expect(reported.single.error, isA<StateError>());
      expect(reported.single.stack.toString(), isNotEmpty);
    });

    test('an expected error is not reported — it is a business rule working', () async {
      // A Sentry full of `PermissionDenied` stops being read in two weeks, and
      // then the quality metric is gone.
      await expectLater(
        _Source().run<void>(
          () => throw const sb.PostgrestException(message: 'denied', code: '42501'),
        ),
        throwsA(isA<PermissionDeniedException>()),
      );

      expect(reported, isEmpty);
    });

    test('a successful call reports nothing', () async {
      expect(await _Source().run(() async => 7), 7);
      expect(reported, isEmpty);
    });

    test('with no hook filled in — every build without a DSN — nothing throws', () async {
      hooks.reportUnexpected = null;

      await expectLater(
        _Source().run<void>(() => throw StateError('boom')),
        throwsA(isA<UnexpectedException>()),
      );
    });
  });

  group('RemoteDataSource.run — PocketBase errors', () {
    ClientException failing(int status, {Map<String, dynamic>? body, Map<String, dynamic>? data}) => ClientException(
      statusCode: status,
      response: body ?? FakePocketBase.errorBody(status, data: data ?? const {}),
    );

    test('a 500 is reported with the raw error and a stack', () async {
      final error = failing(500);
      await expectLater(
        _Source().run<void>(() => throw error),
        throwsA(isA<UnexpectedException>()),
      );
      expect(reported, hasLength(1));
      expect(reported.single.error, same(error));
      expect(reported.single.stack.toString(), isNotEmpty);
    });

    test('expected errors are not reported', () async {
      final cases = <(ClientException, Matcher)>[
        (failing(404), isA<NotFoundException>()),
        (failing(403), isA<PermissionDeniedException>()),
        (failing(400, data: FakePocketBase.notUnique('cnpj')), isA<DuplicateException>()),
        (failing(429), isA<NetworkException>()),
        (failing(0), isA<NetworkException>()),
        (
          failing(
            400,
            body: FakePocketBase.batchError(
              0,
              FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('cnpj')),
            ),
          ),
          isA<DuplicateException>(),
        ),
      ];
      for (final (error, matcher) in cases) {
        await expectLater(_Source().run<void>(() => throw error), throwsA(matcher));
      }
      expect(reported, isEmpty);
    });

    test('a batch without any response is a defect and is reported', () async {
      final error = failing(
        400,
        data: {
          'requests': {'code': 'validation_length_too_long'},
        },
      );
      await expectLater(
        _Source().run<void>(() => throw error),
        throwsA(isA<UnexpectedException>()),
      );
      expect(reported, hasLength(1));
    });
  });
}
