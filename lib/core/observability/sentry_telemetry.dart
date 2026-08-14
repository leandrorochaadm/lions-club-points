import 'dart:async';

import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sends **unexpected** failures to Sentry, and nothing else.
///
/// Expected failures never reach here: that rule lives in `RemoteDataSource`
/// (at the source) and in `sentry_policy.dart` (as the safety net). A Sentry
/// full of `PermissionDenied` and `YearClosed` stops being read in two weeks,
/// and then the quality metric is gone.
class SentryTelemetry extends BaseTelemetry {
  /// The **only** legible tag on the web, because we are the ones writing it.
  ///
  /// There is no free `operation` tag: `runtimeType` is minified by dart2js
  /// like everything else. What names the place is the symbolicated stack; what
  /// lets the dashboard filter "errors on the participation screen" is this.
  ///
  /// There is no `release` tag either — it is already a first-class field of
  /// the event, set in `init`. Repeating it as a tag creates two fields with
  /// the same name, free to drift apart.
  static const String screenTag = 'screen';

  @override
  void captureError(Object error, StackTrace? stack) {
    // Never awaited: the screen does not wait on the network, and a send that
    // fails dies inside the SDK.
    unawaited(
      Sentry.captureException(
        error,
        stackTrace: stack,
        withScope: (scope) => scope.setTag(screenTag, currentScreen),
      ),
    );
  }

  /// Funnels are not Sentry's business — that is PostHog's half of the split,
  /// and keeping it that way is what stops the two from answering the same
  /// question with different numbers.
  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) {}

  /// No `Sentry.setUser`: `sendDefaultPii` is off, and the login of this system
  /// **is** the person's WhatsApp number. Who the person is belongs to PostHog,
  /// as a uuid.
  @override
  void identify(String? userId, {String? clubId}) {}

  @override
  void onScreen(String routePattern, Map<String, Object?> props) {
    unawaited(
      Sentry.addBreadcrumb(
        // In English, like the whole payload: no Portuguese character goes out
        // to either tool.
        Breadcrumb(category: 'navigation', message: 'screen changed', data: {screenTag: routePattern}),
      ),
    );
  }
}
