// Roda `tool/publish_snapshots` pelo executor do Flutter.
//
// Existe enquanto o pacote antigo (`supabase_flutter`, que puxa `dart:ui`)
// estiver na cadeia de imports e o `dart run` não compilar. O passo 27 o mantém;
// o passo extra que apaga a quarentena o remove e passa a usar
// `fvm dart run tool/publish_snapshots.dart`. Fica em `tool/` para o
// `flutter test` da suíte (pasta `test/`) não o rodar.
//
//   env PB_URL=… PB_SUPERUSER_EMAIL=… PB_SUPERUSER_PASSWORD=… \
//     PUBLISH_SNAPSHOTS_ARGS='--apply' fvm flutter test tool/publish_snapshots_runner_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'publish_snapshots/publish_snapshots_command.dart';

void main() {
  test('publish snapshots', () async {
    final raw = Platform.environment['PUBLISH_SNAPSHOTS_ARGS'] ?? '';
    final args = raw.split(' ').where((arg) => arg.isNotEmpty).toList();
    final code = await runPublishSnapshots(args, environment: Platform.environment, out: stdout);
    expect(code, 0, reason: 'publish_snapshots exited with $code');
  }, timeout: Timeout.none);
}
