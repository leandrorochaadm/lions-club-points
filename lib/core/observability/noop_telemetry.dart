import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// Telemetry that does nothing.
///
/// This is what `telemetryProvider` returns with no `SENTRY_DSN` and no
/// posthog-js loaded — the situation of `flutter run`, `tool/run.sh` and
/// `flutter test`. It is why no test needs an override to stay off the network.
///
/// **It is not the demo path**, which measures into a project of its own.
class NoopTelemetry implements Telemetry {
  const NoopTelemetry();

  @override
  String get currentScreen => '';

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) {}

  @override
  void captureError(Object error, StackTrace? stack) {}

  @override
  void identify(String? userId, {String? clubId}) {}

  @override
  void setScreen(String routePattern, {Map<String, Object?> props = const {}}) {}
}
