import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart' as hooks;

/// Path reported when the router matched nothing — the `errorBuilder` case.
///
/// The only path this feature invents, and the reason it is in English while
/// the other route patterns stay in Portuguese: those are the public addresses
/// shared on WhatsApp, this one is new code.
const String kNotFoundScreen = '/not-found';

/// Turns navigation into the **single** "screen opened" signal of the app.
///
/// It listens to the [GoRouter]'s delegate — which is a `Listenable` — and
/// reads `currentConfiguration.fullPath`, the route **pattern** already built
/// by go_router (`/c/:slug/:ano/associado/:id`). Nothing here ever touches the
/// real URL, so there is no hand-written regex that could let a uuid through.
///
/// It is **not** a `NavigatorObserver`, and that is not a preference: the
/// `GoRoute`s of this app are declared with `builder:` and no `name:`, so the
/// `Route` handed to an observer carries no URL — and `didPop` hands over the
/// route that *left*, which would record the screen the user just abandoned.
class TelemetryRouteObserver {
  TelemetryRouteObserver({
    required GoRouter router,
    required Telemetry telemetry,
    required bool Function() isSignedIn,
  }) : _router = router,
       _telemetry = telemetry,
       _isSignedIn = isSignedIn;

  final GoRouter _router;
  final Telemetry _telemetry;
  final bool Function() _isSignedIn;

  /// Last pattern announced. The delegate notifies more than once for the same
  /// navigation, and without this the funnel would count two pageviews.
  String? _lastScreen;

  /// Starts listening, and announces the screen already in view.
  void start() {
    _router.routerDelegate.addListener(_onRouteChanged);
    _onRouteChanged();
  }

  void dispose() => _router.routerDelegate.removeListener(_onRouteChanged);

  void _onRouteChanged() {
    final matched = _router.routerDelegate.currentConfiguration.fullPath;
    final screen = matched.isEmpty ? kNotFoundScreen : matched;
    if (screen == _lastScreen) return;
    _lastScreen = screen;

    // The hook is what gives `beforeSend` the current screen with no container
    // in hand.
    hooks.currentScreen = screen;

    // Whether the ranking was opened by a visitor or by someone with a session
    // is a **property**, not an event of its own: two events for the same
    // moment and a year from now nobody knows which one the funnel was built
    // on.
    _telemetry.setScreen(
      screen,
      props: {
        EventProps.source: _isSignedIn() ? EventSources.signedIn : EventSources.public,
      },
    );
  }
}
