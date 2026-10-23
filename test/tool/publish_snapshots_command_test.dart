import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../tool/publish_snapshots/publish_snapshots_command.dart';
import '../helpers/fake_pocketbase.dart';
import '../helpers/fake_session.dart';

const _password = 'secret-pass';

Map<String, String> get _env => {
  'PB_URL': 'http://127.0.0.1:8099',
  'PB_SUPERUSER_EMAIL': 'admin@local.test',
  'PB_SUPERUSER_PASSWORD': _password,
};

Map<String, dynamic> _rec(String collection, Map<String, dynamic> data) => {
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2026-01-01 10:00:00.000Z',
  'updated': '2026-01-01 10:00:00.000Z',
  ...data,
};

final _superuser = authResponse({'id': 'su1', 'collectionName': '_superusers', 'email': 'admin@local.test'});

String _collectionOf(PbCall call) {
  final parts = call.uri.pathSegments;
  return parts.length > 2 && parts[1] == 'collections' ? parts[2] : '';
}

class _Harness {
  _Harness({FakePbHandler? admin, FakePbHandler? anonymous, List<Map<String, dynamic>>? clubs})
    : _clubs = clubs ?? [_clubRecord('c1', 'Alfa'), _clubRecord('c2', 'Beta')] {
    adminFake = FakePocketBase(onRequest: admin ?? _defaultAdmin);
    anonFake = FakePocketBase(onRequest: anonymous ?? _defaultAnonymous);
  }

  final List<Map<String, dynamic>> _clubs;
  late final FakePocketBase adminFake;
  late final FakePocketBase anonFake;
  final out = StringBuffer();

  static Map<String, dynamic> _clubRecord(String id, String name, {String blockedAt = ''}) => _rec('club', {
    'id': id,
    'name': name,
    'slug': 's-$id',
    'blocked_at': blockedAt,
  });

  http.Response _defaultAdmin(PbCall call) {
    if (call.uri.path.endsWith('/auth-with-password')) return FakePocketBase.json(_superuser);
    if (call.method == 'POST') return FakePocketBase.json(_rec(_collectionOf(call), {}));
    if (_collectionOf(call) == 'club') return FakePocketBase.json(FakePocketBase.listPage(_clubs));
    if (_collectionOf(call) == 'activity' && call.fields == 'lions_year') {
      return FakePocketBase.json(
        FakePocketBase.listPage([
          _rec('activity', {'lions_year': 2025}),
        ]),
      );
    }
    return FakePocketBase.json(FakePocketBase.listPage(const []));
  }

  http.Response _defaultAnonymous(PbCall call) {
    final collection = _collectionOf(call);
    final slug = call.query['slug'];
    if (collection == 'public_club') {
      return FakePocketBase.json(
        FakePocketBase.listPage([
          _rec('public_club', {'club': 'x', 'name': 'N', 'points_table': <Object>[], 'years': <Object>[]}),
        ]),
      );
    }
    if (collection == 'public_year' && slug != null) {
      return FakePocketBase.json(
        FakePocketBase.listPage([
          _rec('public_year', {
            'club': 'x',
            'lions_year': 2026,
            'status': <String, Object>{},
            'scores': <Object>[],
            'statements': <String, Object>{},
          }),
        ]),
      );
    }
    return FakePocketBase.json(FakePocketBase.listPage(const []));
  }

  Future<int> run(List<String> args, {Map<String, String>? environment}) {
    final clients = [adminFake.client, anonFake.client];
    var next = 0;
    return runPublishSnapshots(
      args,
      environment: environment ?? _env,
      out: out,
      clientFactory: (_) => clients[next++],
      now: () => DateTime(2026, 9, 10),
    );
  }

  List<PbCall> writes(FakePocketBase fake) => [
    for (final call in fake.calls)
      if (call.method != 'GET' && !call.uri.path.endsWith('/auth-with-password')) call,
  ];
}

void main() {
  test('should list targets and write nothing when no flag is given', () async {
    final h = _Harness();
    final code = await h.run([]);

    expect(code, 0, reason: h.out.toString());
    expect(h.out.toString(), contains('Alfa [s-c1]'));
    expect(h.out.toString(), contains('2026-2027, 2025-2026'));
    expect(h.out.toString(), contains('Simulação: nada foi gravado'));
    expect(h.writes(h.adminFake), isEmpty);
    expect(h.anonFake.calls, isEmpty);
  });

  test('should write public_club and public_year and exit 0 when applying', () async {
    final h = _Harness();
    final code = await h.run(['--apply']);

    expect(code, 0, reason: h.out.toString());
    final created = h.writes(h.adminFake).map(_collectionOf).toList();
    expect(created.where((c) => c == 'public_club'), hasLength(4));
    expect(created.where((c) => c == 'public_year'), hasLength(4));
    expect(h.out.toString(), contains('s-c1 2026-2027: publicado'));
    expect(h.out.toString(), contains('visível na página pública'));
  });

  test('should verify with the anonymous client and the slug', () async {
    final h = _Harness();
    await h.run(['--apply']);

    expect(h.anonFake.calls, isNotEmpty);
    for (final call in h.anonFake.calls) {
      expect(call.method, 'GET');
      expect(['public_club', 'public_year'], contains(_collectionOf(call)));
      expect(call.query['slug'], startsWith('s-c'));
      expect(call.uri.path, isNot(contains('auth-with-password')));
    }
  });

  test('should exit 0 when there are no clubs', () async {
    final h = _Harness(clubs: const []);
    expect(await h.run(['--apply']), 0);
    expect(h.out.toString(), contains('Nenhum clube encontrado.'));
  });

  test('should exit 1 when listing clubs fails', () async {
    final h = _Harness(
      admin: (call) => call.uri.path.endsWith('/auth-with-password')
          ? FakePocketBase.json(_superuser)
          : FakePocketBase.json(FakePocketBase.errorBody(403), status: 403),
    );
    expect(await h.run([]), 1);
    expect(h.out.toString(), isNot(contains('Erro inesperado')));
  });

  test('should exit 1 when a publication fails', () async {
    final h = _Harness(
      admin: (call) {
        if (call.uri.path.endsWith('/auth-with-password')) return FakePocketBase.json(_superuser);
        if (call.method == 'POST' && _collectionOf(call) == 'public_year') {
          return FakePocketBase.json(FakePocketBase.errorBody(403), status: 403);
        }
        if (call.method == 'POST') return FakePocketBase.json(_rec(_collectionOf(call), {}));
        if (_collectionOf(call) == 'club') {
          return FakePocketBase.json(FakePocketBase.listPage([_Harness._clubRecord('c1', 'Alfa')]));
        }
        return FakePocketBase.json(FakePocketBase.listPage(const []));
      },
    );
    expect(await h.run(['--apply']), 1);
  });

  test('should exit 2 without requests when a variable is missing', () async {
    final h = _Harness();
    final code = await h.run([], environment: {..._env}..remove('PB_SUPERUSER_EMAIL'));
    expect(code, 2);
    expect(h.out.toString(), contains('PB_SUPERUSER_EMAIL'));
    expect(h.adminFake.calls, isEmpty);
    expect(h.anonFake.calls, isEmpty);
  });

  test('should print usage and exit 0 on help', () async {
    final h = _Harness();
    expect(await h.run(['--help'], environment: {}), 0);
    expect(h.out.toString(), contains('--apply'));
    expect(h.adminFake.calls, isEmpty);
  });

  test('should exit 3 when the superuser login is rejected', () async {
    final h = _Harness(admin: (_) => FakePocketBase.json(FakePocketBase.errorBody(400), status: 400));
    expect(await h.run([]), 3);
    expect(h.out.toString(), contains('O PocketBase recusou o login do superusuário.'));
  });

  test('should exit 3 when the server is unreachable', () async {
    final h = _Harness(admin: (_) => throw http.ClientException('offline'));
    expect(await h.run([]), 3);
    expect(h.out.toString(), contains('Não foi possível falar com o PocketBase.'));
  });

  test('should never print the password or the token', () async {
    final h = _Harness();
    await h.run(['--apply']);
    final printed = h.out.toString();
    expect(printed, isNot(contains(_password)));
    expect(printed, isNot(contains(_superuser['token'] as String)));
  });

  test('should exit 1 on an unexpected error', () async {
    final h = _Harness();
    final code = await runPublishSnapshots(
      ['--apply'],
      environment: _env,
      out: h.out,
      clientFactory: (_) => throw StateError('boom'),
    );
    expect(code, 1);
    expect(h.out.toString(), contains('Erro inesperado: StateError'));
  });
}
