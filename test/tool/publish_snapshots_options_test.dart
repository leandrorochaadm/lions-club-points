import 'package:flutter_test/flutter_test.dart';

import '../../tool/publish_snapshots/publish_snapshots_options.dart';

Map<String, String> _env({String url = 'http://127.0.0.1:8099'}) => {
  'PB_URL': url,
  'PB_SUPERUSER_EMAIL': 'admin@local.test',
  'PB_SUPERUSER_PASSWORD': 'secret-pass',
};

void main() {
  test('should default to a dry run', () {
    final options = PublishSnapshotsOptions.parse([], _env());
    expect(options.apply, isFalse);
    expect(options.help, isFalse);
    expect(PublishSnapshotsOptions.parse(['--apply'], _env()).apply, isTrue);
  });

  test('should name the missing variable', () {
    for (final name in ['PB_URL', 'PB_SUPERUSER_EMAIL', 'PB_SUPERUSER_PASSWORD']) {
      final env = _env()..[name] = '';
      expect(
        () => PublishSnapshotsOptions.parse([], env),
        throwsA(isA<PublishSnapshotsUsageException>().having((e) => e.message, 'message', contains(name))),
      );
      expect(
        () => PublishSnapshotsOptions.parse([], _env()..remove(name)),
        throwsA(isA<PublishSnapshotsUsageException>()),
      );
    }
  });

  test('should never put a secret value in the message', () {
    expect(
      () => PublishSnapshotsOptions.parse([], _env(url: 'ftp://x')),
      throwsA(
        isA<PublishSnapshotsUsageException>().having((e) => e.message, 'message', isNot(contains('secret-pass'))),
      ),
    );
  });

  test('should reject a remote host without a matching allow-remote', () {
    final env = _env(url: 'https://exemplo.com');
    expect(() => PublishSnapshotsOptions.parse([], env), throwsA(isA<PublishSnapshotsUsageException>()));
    expect(() => PublishSnapshotsOptions.parse(['--dry-run'], env), throwsA(isA<PublishSnapshotsUsageException>()));
    expect(
      () => PublishSnapshotsOptions.parse(['--apply', '--allow-remote', 'outro.com'], env),
      throwsA(isA<PublishSnapshotsUsageException>()),
    );
  });

  test('should accept a remote host with a matching allow-remote', () {
    final options = PublishSnapshotsOptions.parse(
      ['--apply', '--allow-remote', 'Exemplo.com'],
      _env(url: 'https://exemplo.com'),
    );
    expect(options.isLocal, isFalse);
    expect(options.apply, isTrue);
  });

  test('should treat loopback hosts as local', () {
    for (final url in ['http://127.0.0.1:8099', 'http://localhost:8099', 'http://[::1]:8099']) {
      expect(PublishSnapshotsOptions.parse([], _env(url: url)).isLocal, isTrue, reason: url);
    }
  });

  test('should reject conflicting or unknown arguments', () {
    for (final args in [
      ['--apply', '--dry-run'],
      ['--nope'],
      ['--allow-remote'],
      ['--allow-remote', '--apply'],
    ]) {
      expect(
        () => PublishSnapshotsOptions.parse(args, _env()),
        throwsA(isA<PublishSnapshotsUsageException>()),
        reason: '$args',
      );
    }
    expect(
      () => PublishSnapshotsOptions.parse([], _env(url: 'pb.test')),
      throwsA(isA<PublishSnapshotsUsageException>()),
    );
    expect(
      () => PublishSnapshotsOptions.parse([], _env(url: 'http://')),
      throwsA(isA<PublishSnapshotsUsageException>()),
    );
  });

  test('should not require variables for help', () {
    expect(PublishSnapshotsOptions.parse(['--help'], {}).help, isTrue);
    expect(PublishSnapshotsOptions.parse(['-h'], {}).help, isTrue);
  });
}
