import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// Off the web there is no posthog-js — this is what the test VM compiles.
///
/// **It counts for coverage**, and that is why it has a test of its own: it is
/// the file `telemetry_providers.dart` imports under `flutter test`, so `lcov`
/// sees it and charges for its lines.
class PostHogTelemetry extends BaseTelemetry {
  /// Always `false` off the web, so the provider never builds one.
  ///
  /// It is the compile-time answer the provider asks for — see the web
  /// implementation for why the runtime one would be wrong there.
  static bool get isSupported => false;

  /// Always `false` off the web.
  static bool get isAvailable => false;

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) {}

  @override
  void captureError(Object error, StackTrace? stack) {}

  @override
  void identify(String? userId, {String? clubId}) {}

  @override
  void onScreen(String routePattern, Map<String, Object?> props) {}
}
