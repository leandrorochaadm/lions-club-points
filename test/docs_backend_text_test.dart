import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const List<String> docs = ['README.md', 'SETUP.md'];

// Padrão montado em pedaços para o próprio teste não aparecer na varredura.
final RegExp _previousBackend = RegExp(
  'supa'
  'base|post'
  'grest|go'
  'true|'
  r'rpc\(',
  caseSensitive: false,
);

void main() {
  test('should keep README and SETUP free of the previous backend', () {
    final found = <String>[];
    for (final doc in docs) {
      final lines = File(doc).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_previousBackend.hasMatch(lines[i])) found.add('$doc:${i + 1}');
      }
    }
    expect(found, isEmpty, reason: 'Backend anterior em: $found');
  });

  test('should point SETUP links to existing files', () {
    final text = File('SETUP.md').readAsStringSync();
    final missing = <String>[];
    for (final match in RegExp(r'\]\(([^)]+)\)').allMatches(text)) {
      final target = match.group(1)!;
      if (target.startsWith('http') || target.startsWith('#') || target.startsWith('mailto:')) continue;
      final path = target.split('#').first;
      if (path.isEmpty) continue;
      if (!File(path).existsSync() && !Directory(path).existsSync()) missing.add(path);
    }
    expect(missing, isEmpty, reason: 'Links quebrados: $missing');
  });

  test('should mention PocketBase and link SETUP from README', () {
    final text = File('README.md').readAsStringSync();
    expect(text, contains('PocketBase'));
    expect(text, contains('](SETUP.md)'));
  });
}
