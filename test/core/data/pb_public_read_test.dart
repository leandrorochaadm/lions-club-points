import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_public_read.dart';
import 'package:pocketbase/pocketbase.dart';

String _token({required Duration validFor}) {
  String part(Map<String, Object?> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(validFor).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.sig';
}

PocketBase _client(String? collection, {Duration validFor = const Duration(days: 1)}) {
  final pb = PocketBase('http://pb.test');
  if (collection != null) {
    pb.authStore.save(_token(validFor: validFor), RecordModel({'id': 'u1', 'collectionName': collection}));
  }
  return pb;
}

void main() {
  test('query carries the slug', () {
    expect(PbPublicRead.query('s'), {'slug': 's'});
  });

  test('anonymous and users sessions have no superuser filter', () {
    for (final pb in [_client(null), _client('users')]) {
      expect(PbPublicRead.superuserFilter(pb, 's'), isNull);
      expect(PbPublicRead.filter(pb, 's'), isNull);
      expect(PbPublicRead.filter(pb, 's', 'lions_year = 2026'), 'lions_year = 2026');
    }
  });

  test('superuser session filters by slug and unblocked club', () {
    final pb = _client('_superusers');
    final filter = PbPublicRead.superuserFilter(pb, 's')!;

    expect(filter, contains('club.slug = "s"'));
    expect(filter, contains('club.blocked_at = ""'));
    expect(PbPublicRead.filter(pb, 's', 'lions_year = 2026'), startsWith('lions_year = 2026 && club.slug = "s"'));
  });

  test('expired superuser token has no filter', () {
    final pb = _client('_superusers', validFor: const Duration(days: -1));

    expect(PbPublicRead.superuserFilter(pb, 's'), isNull);
  });

  test('slug with quotes is escaped', () {
    final filter = PbPublicRead.superuserFilter(_client('_superusers'), "o'clube")!;

    expect(filter, contains('club.slug = "o\'clube"'));
    expect(filter, isNot(contains("'o'clube'")));
  });
}
