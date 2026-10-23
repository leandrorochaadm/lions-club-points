import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Arquivos que ainda podem citar o backend antigo: só existem porque testes
/// protegidos os importam. A lista só pode encolher.
const Set<String> quarantine = {
  'lib/core/config/app_config.dart',
  'lib/core/error/legacy_error_mapper.dart',
  'lib/core/providers/pocketbase_providers.dart',
  'lib/core/providers/pocketbase_providers.g.dart',
  'lib/core/providers/supabase_providers.dart',
  'lib/features/activities/data/datasources/activity_remote_data_source.dart',
  'lib/features/activities/data/datasources/supabase_activity_remote_data_source.dart',
  'lib/features/admin/data/datasources/legacy_admin_remote_data_source.dart',
  'lib/features/auth/data/auth_repository.dart',
  'lib/features/auth/data/supabase_auth_repository.dart',
  'lib/features/club/data/datasources/club_remote_data_source.dart',
  'lib/features/club/data/datasources/supabase_club_remote_data_source.dart',
  'lib/features/members/data/datasources/member_remote_data_source.dart',
  'lib/features/members/data/datasources/supabase_member_remote_data_source.dart',
  'lib/features/ranking/data/datasources/ranking_remote_data_source.dart',
  'lib/features/ranking/data/datasources/supabase_ranking_remote_data_source.dart',
  'pubspec.yaml',
  'tool/publish_snapshots_runner_test.dart',
};

const List<String> scannedRoots = [
  'lib',
  'tool',
  '.github',
  'web',
  'worker',
  'docs',
  'pb_migrations',
];

const List<String> scannedRootFiles = [
  'run.sh',
  'deploy.sh',
  'wrangler.jsonc',
  '.env.local.example',
  '.gitignore',
  'requisitos-lions-ji-parana.md',
  'pubspec.yaml',
  'analysis_options.yaml',
];

// Padrão montado em pedaços para o próprio teste não aparecer na varredura.
final RegExp _legacy = RegExp(
  '${'supa'
      'base'}|${'post'
      'grest'}|${'go'
      'true'}|${r'rpc\('}',
  caseSensitive: false,
);
final RegExp _legacyName = RegExp(
  'supa'
  'base',
  caseSensitive: false,
);

List<File> _scannedFiles() => [
  for (final root in scannedRoots)
    if (Directory(root).existsSync()) ...Directory(root).listSync(recursive: true).whereType<File>(),
  for (final path in scannedRootFiles)
    if (File(path).existsSync()) File(path),
].where((f) => !f.path.contains('__pycache__')).toList();

String _rel(File f) => f.path.replaceAll('\\', '/');

void main() {
  test('should keep backend legacy text inside the quarantine', () {
    final outside = <String>[];
    for (final file in _scannedFiles()) {
      final String text;
      try {
        text = utf8.decode(file.readAsBytesSync());
      } on FormatException {
        continue;
      }
      if (_legacy.hasMatch(text) && !quarantine.contains(_rel(file))) {
        outside.add(_rel(file));
      }
    }
    expect(outside, isEmpty, reason: 'Fora da quarentena: $outside');
  });

  test('should keep legacy file names inside the quarantine', () {
    final outside = [
      for (final file in _scannedFiles())
        if (_legacyName.hasMatch(file.uri.pathSegments.last) && !quarantine.contains(_rel(file))) _rel(file),
    ];
    expect(outside, isEmpty, reason: 'Fora da quarentena: $outside');
  });

  test('should not ship the old database folder or scripts', () {
    expect(
      Directory(
        'supa'
        'base',
      ).existsSync(),
      isFalse,
    );
    expect(File('tool/db.sh').existsSync(), isFalse);
    expect(File('tool/db_test.sh').existsSync(), isFalse);
  });
}
