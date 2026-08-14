import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// Forwards every call to all configured implementations.
///
/// **Swallows each one's exception in isolation**, and that is a requirement: a
/// telemetry failure must not take down the secretary's screen in the middle of
/// a meeting, nor stop the other tool from receiving the same event.
class FanOutTelemetry extends BaseTelemetry {
  FanOutTelemetry(this._targets);

  final List<Telemetry> _targets;

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) =>
      _each((target) => target.track(event, props: props));

  @override
  void captureError(Object error, StackTrace? stack) => _each((target) => target.captureError(error, stack));

  @override
  void identify(String? userId, {String? clubId}) => _each((target) => target.identify(userId, clubId: clubId));

  /// The screen is kept here too — [BaseTelemetry] already did it before this
  /// runs —, so reading it never depends on a target answering.
  @override
  void onScreen(String routePattern, Map<String, Object?> props) =>
      _each((target) => target.setScreen(routePattern, props: props));

  void _each(void Function(Telemetry) action) {
    for (final target in _targets) {
      try {
        action(target);
        // Telemetry never takes the screen down: any error dies here, and the
        // next implementation still receives the same event.
      } catch (_) {}
    }
  }
}
