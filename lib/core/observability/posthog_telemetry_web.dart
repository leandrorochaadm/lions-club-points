import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// posthog-js through JS interop — no `posthog_flutter` package.
///
/// The target here is exclusively web (a PWA on Cloudflare; there is no
/// Android or iOS build in this repository), and `posthog_flutter` on the web
/// is a wrapper around `posthog-js` anyway, bringing native plugins and a
/// method channel this project would never use. The project already depends on
/// `web:` and already has three cases of conditional interop.
///
/// The key and the whole configuration live in `web/index.html`: **the browser
/// is what knows whether there is PostHog**, and the Dart side just asks.
class PostHogTelemetry extends BaseTelemetry {
  static JSObject? get _posthog => globalContext.getProperty<JSObject?>('posthog'.toJS);

  /// `true` where posthog-js can exist at all — the web.
  ///
  /// **This is what the provider asks, and it is a compile-time answer on
  /// purpose.** Asking [isAvailable] there would read the script's state once,
  /// on the first frame, before the CDN has answered: PostHog would be dropped
  /// from the fan-out for the whole session, silently, on every cold load.
  static bool get isSupported => true;

  /// `true` only once the script has really loaded.
  ///
  /// **`globalContext.has('posthog')` is not enough**: the official snippet
  /// defines `window.posthog` as a stub *before* fetching the script, so `has`
  /// answers `true` even with an ad blocker in the way. This getter tells the
  /// two apart, and is what the dashboard-side question ("did PostHog really
  /// come up?") should use.
  static bool get isAvailable {
    final posthog = _posthog;
    if (posthog == null) return false;
    return posthog.getProperty<JSAny?>('__loaded'.toJS).isTruthy.toDart;
  }

  /// Properties every event carries: the screen (never the real URL) and the
  /// environment, so the demo can be told apart even inside its own project.
  Map<String, Object?> _payload(Map<String, Object?> props) => {
    ...withScreen(props),
    EventProps.environment: AppConfig.environment,
  };

  /// Sends whenever `window.posthog` exists — **not** only once
  /// `__loaded` is true.
  ///
  /// The snippet defines the object only inside the `POSTHOG_KEY` guard, so its
  /// mere existence already means "PostHog is configured here". Between that
  /// and the script arriving, the official stub **queues the call and replays
  /// it** once the real library loads — that is what the stub is for. Gating on
  /// `__loaded` would throw away exactly the events of the first moments,
  /// starting with the `\$pageview` that opens funnel C.
  ///
  /// With an ad blocker the script never arrives and the queue simply grows in
  /// memory — a few dozen small objects for one session, which is the cheaper
  /// half of the trade.
  void _capture(String event, Map<String, Object?> props) {
    final posthog = _posthog;
    if (posthog == null) return;
    posthog.callMethod<JSAny?>('capture'.toJS, event.toJS, props.jsify());
  }

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) => _capture(event.name, _payload(props));

  /// PostHog is not where errors go — Sentry is, and keeping the split is what
  /// stops the two from answering the same question with different numbers.
  @override
  void captureError(Object error, StackTrace? stack) {}

  /// Binds the events to a person. `null` unbinds — without it, the president
  /// and the secretary sharing the club's computer become one person and
  /// retention lies.
  ///
  /// **No `group()`:** Group Analytics is a paid add-on, outside the free plan.
  /// The club travels as an event property and as a person property, which is
  /// all that grouping by club needs.
  @override
  void identify(String? userId, {String? clubId}) {
    final posthog = _posthog;
    if (posthog == null) return;

    if (userId == null) {
      posthog.callMethod<JSAny?>('reset'.toJS);
      return;
    }

    final personProps = <String, Object?>{EventProps.clubId: ?clubId};
    posthog.callMethod<JSAny?>('identify'.toJS, userId.toJS, personProps.jsify());
  }

  /// The **only** emitter of `$pageview` in the app.
  @override
  void onScreen(String routePattern, Map<String, Object?> props) => _capture(r'$pageview', _payload(props));
}
