import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/record_id.dart';

void main() {
  test('generates ids in the PocketBase format', () {
    final pattern = RegExp(r'^[a-z0-9]{15}$');
    for (var i = 0; i < 1000; i++) {
      expect(RecordId.generate(), matches(pattern));
    }
  });

  test('same seed gives the same sequence', () {
    final a = Random(42);
    final b = Random(42);
    for (var i = 0; i < 10; i++) {
      expect(RecordId.generate(a), RecordId.generate(b));
    }
  });

  test('secure ids are all distinct', () {
    final ids = {for (var i = 0; i < 1000; i++) RecordId.generate()};
    expect(ids, hasLength(1000));
  });

  test('alphabet has 36 distinct characters', () {
    expect(RecordId.alphabet.length, 36);
    expect(RecordId.alphabet.split('').toSet(), hasLength(36));
  });
}
