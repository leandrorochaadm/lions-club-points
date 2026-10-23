import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';

void main() {
  test('without --dart-define the app points to no server', () {
    expect(AppConfig.pocketBaseUrl, isEmpty);
    expect(AppConfig.isConfigured, isFalse);
  });
}
