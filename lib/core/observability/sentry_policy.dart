/// What may reach Sentry, as **pure functions** — so it can be tested.
///
/// The policy is applied twice on purpose. At the source, `RemoteDataSource`
/// only reports what `mapSupabaseError` classified as unexpected. Here is the
/// safety net: `SentryFlutter.init` also captures on its own — through
/// `FlutterError.onError`, `PlatformDispatcher.instance.onError` and the guarded
/// zone —, and every `Failure` thrown by `ResultX.unwrap()` that escapes an
/// unobserved async callback comes in that way, `NetworkFailure` and
/// `PermissionDenied` included. Without this the table holds for half the paths
/// and the other half lands on the dashboard with nobody having asked for it.
library;

import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/privacy.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Decides whether [event] goes out, and scrubs what does.
///
/// Three things happen here, and each has its own reason:
///
/// - **an expected failure is dropped** — business rules working are not
///   defects, and a spike in them is a usability signal that belongs in the
///   funnel;
/// - **`request.url` becomes the route pattern** — the real URL carries slug,
///   year and member uuid;
/// - **`request.headers` are wiped** — they carry the session token.
SentryEvent? filterEvent(SentryEvent event, {required String screen}) {
  if (_isExpected(event.throwable)) return null;

  final request = event.request;
  if (request == null) return event;

  // A request is rebuilt rather than edited: `headers` is an unmodifiable map,
  // and `copyWith` is deprecated in the SDK.
  event.request = SentryRequest(
    // The origin comes from the event's own URL, not from `Uri.base`: that is
    // the one that needs reducing, and the one that exists here.
    url: scrubUri(Uri.tryParse(request.url ?? '') ?? Uri(), pattern: screen),
    method: request.method,
    queryString: '',
    cookies: '',
    headers: const {},
  );
  return event;
}

/// Secondary net over breadcrumbs — the one that counts is turning them off at
/// `init` (`recordHttpBreadcrumbs`, `enableUserInteractionBreadcrumbs`,
/// `enablePrintBreadcrumbs`).
///
/// It is secondary because this callback may not be reached at all for an
/// automatic breadcrumb: on the web, what instruments `console`, `fetch`, `xhr`
/// and clicks is the JavaScript SDK that `SentryFlutter.init` injects, and
/// nothing documents that those crumbs pass through the Dart side. And the
/// stakes are real — a Supabase URL carries `?id=eq.<uuid>`, and a click
/// breadcrumb carries the label of the widget touched, which on an attendance
/// list **is the member's name**.
Breadcrumb? filterBreadcrumb(Breadcrumb breadcrumb, {required String screen}) {
  if (_droppedCategories.contains(breadcrumb.category)) return null;
  if (breadcrumb.category != 'navigation') return breadcrumb;

  // Navigation crumbs are ours, and they travel as the pattern.
  return Breadcrumb(
    category: breadcrumb.category,
    type: breadcrumb.type,
    level: breadcrumb.level,
    timestamp: breadcrumb.timestamp,
    message: 'screen changed',
    data: {'screen': screen},
  );
}

/// Whole categories that never go out — see [filterBreadcrumb].
const Set<String> _droppedCategories = {'console', 'http', 'xhr', 'fetch', 'ui.click', 'ui.input'};

/// `true` for a business rule working: it is not a defect, so it is not an
/// issue.
bool _isExpected(Object? throwable) => switch (throwable) {
  UnexpectedFailure() || UnexpectedException() => false,
  Failure() || AppException() => true,
  _ => false,
};
