import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

Map<String, dynamic> _manifest() => jsonDecode(File('web/manifest.json').readAsStringSync()) as Map<String, dynamic>;

/// Resolves a relative manifest address the way the browser does, against the manifest URL.
Uri _resolveFromManifest(String reference) => Uri.parse('${AppConfig.publicHost}/manifest.json').resolve(reference);

String _accessLink() => Routes.toAccessLink(AppConfig.publicHost, 'tok-joao');

String _pollLink() => Routes.toMemberActivityPollLink(AppConfig.publicHost, 'a1');

void main() {
  group('web manifest', () {
    // REQ-071: João, Android with the app on the home screen, taps the access link: the manifest asks to open it in the app
    test('should capture links in scope when installed', () {
      final manifest = _manifest();
      final launchHandler = manifest['launch_handler'] as Map<String, dynamic>?;

      expect(manifest['handle_links'], 'preferred');
      expect(launchHandler?['client_mode'] as List<dynamic>?, contains('navigate-existing'));
      expect(manifest['display'], 'standalone');
    });

    // REQ-071: João, Android with the app on the home screen, taps the access link: the link is inside the app scope
    test('should keep the access link inside the app scope', () {
      final scope = _manifest()['scope'] as String?;

      expect(scope, isNotNull, reason: 'web/manifest.json must declare `scope`');
      expect(_accessLink(), startsWith(_resolveFromManifest(scope!).toString()));
    });

    // REQ-071: in production the app scope and start address are the site root
    test('should resolve scope and start_url to the site root', () {
      final manifest = _manifest();
      final root = Uri.parse('${AppConfig.publicHost}/');

      expect(manifest['scope'], '.');
      expect(manifest['start_url'], '.');
      expect(_resolveFromManifest(manifest['scope'] as String), root);
      expect(_resolveFromManifest(manifest['start_url'] as String), root);
    });

    // REQ-071: without the app on the home screen, tapping the access link opens the same screen in the browser
    test('should point the access link to the redeem screen', () {
      final link = Uri.parse(_accessLink());

      expect(link.path, Routes.accessLink);
      expect(link.queryParameters['link'], 'tok-joao');
    });

    // REQ-071: the demo build under /demo/ keeps its own scope and does not capture production links
    test('should keep the demo scope under its base href', () {
      final scope = _manifest()['scope'] as String?;

      expect(scope, isNotNull, reason: 'web/manifest.json must declare `scope`');
      expect(Uri.parse('https://example.com/demo/manifest.json').resolve(scope!).path, '/demo/');
    });

    // REQ-071: the access link is an absolute https address of the app host, otherwise it opens in the browser
    test('should build an absolute https access link', () {
      final link = Uri.parse(_accessLink());

      expect(link.scheme, 'https');
      expect(link.host, Uri.parse(AppConfig.publicHost).host);
    });

    // REQ-071: the existing manifest fields stay the same: app name, icons and standalone display
    test('should keep name, icons and standalone display', () {
      final manifest = _manifest();

      expect(manifest['name'], 'Lions Pontos');
      expect(manifest['icons'] as List<dynamic>, hasLength(4));
      expect(manifest['display'], 'standalone');
    });

    // REQ-071 C1: João, Android with the app on the home screen, taps the link of the 20/12 dinner: opens the poll of
    // the 20/12 dinner in the app
    test('should keep the poll link inside the app scope', () {
      final scope = _manifest()['scope'] as String?;

      expect(scope, isNotNull, reason: 'web/manifest.json must declare `scope`');
      expect(_pollLink(), startsWith(_resolveFromManifest(scope!).toString()));
    });

    // REQ-071 C1: João, Android with the app on the home screen, taps the link of the 20/12 dinner: opens the poll of
    // the 20/12 dinner in the app
    test('should build an absolute https poll link of the app host', () {
      final link = Uri.parse(_pollLink());

      expect(link.scheme, 'https');
      expect(link.host, Uri.parse(AppConfig.publicHost).host);
    });

    // REQ-071 C3: Ana, iPhone with the app on the home screen, taps the link: opens the poll of the 20/12 dinner in
    // the browser
    test('should point the poll link to the member poll screen', () {
      final path = Uri.parse(_pollLink()).path;

      expect(path, Routes.toMemberActivityPoll('a1'));
      expect(Routes.parentOf(path), Routes.memberActivities);
    });
  });
}
