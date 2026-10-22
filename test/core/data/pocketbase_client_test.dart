import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pocketbase_client.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _url = 'http://127.0.0.1:8090';

/// JWT sintético com `exp` no futuro; a assinatura não é conferida.
String _token() {
  String part(Map<String, Object?> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.sig';
}

RecordModel _user() => RecordModel({'id': 'abc123abc123abc', 'collectionName': 'users'});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sem nada salvo, o cliente nasce sem sessão', () async {
    final pb = await PocketBaseClient.create(_url);

    expect(pb.authStore.isValid, isFalse);
    expect(pb.baseURL, _url);
  });

  test('a sessão salva volta num segundo cliente', () async {
    final first = await PocketBaseClient.create(_url);
    final token = _token();
    first.authStore.save(token, _user());
    await Future<void>.delayed(Duration.zero);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PocketBaseClient.authStorageKey), isNotNull);

    final second = await PocketBaseClient.create(_url);
    expect(second.authStore.token, token);
    expect(second.authStore.isValid, isTrue);
  });

  test('limpar a sessão remove a chave do armazenamento', () async {
    final pb = await PocketBaseClient.create(_url);
    pb.authStore.save(_token(), _user());
    await Future<void>.delayed(Duration.zero);

    pb.authStore.clear();
    await Future<void>.delayed(Duration.zero);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(PocketBaseClient.authStorageKey), isFalse);
  });
}
