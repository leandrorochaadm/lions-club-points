import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/observability/privacy.dart';

void main() {
  group('scrubUri', () {
    test('drops the query — it carries the invite code, a credential', () {
      final url = Uri.parse('https://lions.app/criar-conta?convite=LIONS-7K2MPX');

      expect(scrubUri(url, pattern: '/criar-conta'), 'https://lions.app/criar-conta');
    });

    test('replaces the real path with the route pattern', () {
      final url = Uri.parse('https://lions.app/c/modelo-7k2m/2026-2027/associado/9f3a-uuid');

      final scrubbed = scrubUri(url, pattern: '/c/:slug/:ano/associado/:id');

      expect(scrubbed, 'https://lions.app/c/:slug/:ano/associado/:id');
      expect(scrubbed, isNot(contains('modelo-7k2m')));
      expect(scrubbed, isNot(contains('9f3a-uuid')));
    });

    test('drops the fragment as well', () {
      final url = Uri.parse('https://lions.app/c/modelo-7k2m/2026-2027#topo');

      expect(scrubUri(url, pattern: '/c/:slug/:ano'), 'https://lions.app/c/:slug/:ano');
    });

    test('a URL with no http origin comes out as the bare pattern', () {
      // The `file:` URI of `flutter test`, and anything else without an origin.
      expect(scrubUri(Uri.parse('file:///tmp/x'), pattern: '/clube'), '/clube');
      expect(scrubUri(Uri()), '');
    });

    test('with no screen seen yet, the bare origin goes out', () {
      final url = Uri.parse('https://lions.app/c/modelo-7k2m/2026-2027');

      // The safe mode is the default: forgetting leaks less, never more.
      expect(scrubUri(url), 'https://lions.app');
    });
  });

  group('optedOut', () {
    test('the stored value turns metrics off on later loads', () {
      expect(
        optedOut(stored: '1', url: Uri.parse('https://lions.app/')),
        isTrue,
      );
    });

    test('the query parameter takes effect right away', () {
      expect(
        optedOut(stored: null, url: Uri.parse('https://lions.app/?no-metrics=1')),
        isTrue,
      );
    });

    test('metrics stay on with neither of them', () {
      expect(
        optedOut(stored: null, url: Uri.parse('https://lions.app/c/modelo-7k2m')),
        isFalse,
      );
    });

    test('a bare parameter with no value still turns them off', () {
      expect(
        optedOut(stored: null, url: Uri.parse('https://lions.app/?no-metrics')),
        isTrue,
      );
    });
  });
}
