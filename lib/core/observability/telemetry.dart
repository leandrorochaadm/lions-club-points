import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';

/// The **observability** boundary.
///
/// It is infrastructure, not domain: nothing under `domain/` or `data/` knows
/// about it, and no third-party package is imported by its callers. That is
/// what keeps the whole suite running without network access — with no key
/// configured the provider returns `NoopTelemetry` and every call does nothing.
abstract class Telemetry {
  /// Route pattern currently in view (`/c/:slug/:ano`), kept from the last
  /// [setScreen] call. Goes out as the `screen` property on **every** event.
  String get currentScreen;

  /// Records a catalog event.
  ///
  /// [EventProps.screen] is filled in by the implementation — callers do not
  /// pass it, and should not.
  void track(AppEvent event, {Map<String, Object?> props = const {}});

  /// Reports an **unexpected** failure. Expected errors never come through
  /// here: that rule lives in `sentry_policy.dart` and in `RemoteDataSource`.
  ///
  /// It does not take the screen: the implementation already holds it, and a
  /// parameter that would always be filled with the same value only creates the
  /// chance of someone filling it with another one.
  void captureError(Object error, StackTrace? stack);

  /// Binds events to a person. `null` unbinds (sign-out) — without it two
  /// accounts on the same browser collapse into a single person.
  void identify(String? userId, {String? clubId});

  /// Announces the screen in view. **The only emitter of `$pageview`** — no
  /// screen emits an "opened" event of its own.
  void setScreen(String routePattern, {Map<String, Object?> props = const {}});
}

/// Base class that keeps the current screen and injects the `screen` property
/// into every event.
///
/// It exists so the real implementations do not repeat — and drift apart on —
/// the same rule.
abstract class BaseTelemetry implements Telemetry {
  String _screen = '';

  @override
  String get currentScreen => _screen;

  @override
  void setScreen(String routePattern, {Map<String, Object?> props = const {}}) {
    _screen = routePattern;
    onScreen(routePattern, props);
  }

  /// What to do with the new screen. Called once [currentScreen] already holds
  /// it.
  void onScreen(String routePattern, Map<String, Object?> props);

  /// An event's properties, with the current screen already in.
  Map<String, Object?> withScreen(Map<String, Object?> props) => {
    ...props,
    EventProps.screen: _screen,
  };
}
