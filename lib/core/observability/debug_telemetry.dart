import 'dart:developer' as developer;

import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// Local log of what the other implementations would send. **Never leaves the
/// browser**, and does not exist in the published build.
///
/// It is wired in `telemetryProvider` behind `kDebugMode && kIsWeb`. The second
/// half of the guard is not decoration: `kDebugMode` is also true under
/// `flutter test`, and without `kIsWeb` the whole suite would stop getting
/// `NoopTelemetry` and start printing hundreds of lines over the failure that
/// matters.
///
/// Because `kDebugMode` is a compile-time constant, tree shaking drops this
/// class from the published bundle — there is no leak to guard against, the
/// code simply does not get there.
///
/// What it cannot see: PocketBase calls, `AsyncValue` transitions, router
/// redirects and provider lifecycles. Those are a different task.
class DebugTelemetry extends BaseTelemetry {
  /// `dart:developer`'s `log()`, not `print`: `avoid_print` is on, and the
  /// Chrome console output is the same.
  static void _write(String message) => developer.log(message, name: 'telemetry');

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) =>
      _write('${event.name.padRight(32)} ${withScreen(props)}');

  @override
  void captureError(Object error, StackTrace? stack) => _write('error $error');

  @override
  void identify(String? userId, {String? clubId}) => _write('identify $userId club=$clubId');

  @override
  void onScreen(String routePattern, Map<String, Object?> props) => _write('screen $routePattern $props');
}
