/// What may reach Sentry, as **pure functions** — so it can be tested.
///
/// The policy is applied twice on purpose. At the source, `RemoteDataSource`
/// only reports what `mapPocketBaseError` classified as unexpected. Here is the
/// safety net: `SentryFlutter.init` also captures on its own — through
/// `FlutterError.onError`, `PlatformDispatcher.instance.onError` and the guarded
/// zone —, and every `Failure` thrown by `ResultX.unwrap()` that escapes an
/// unobserved async callback comes in that way, `NetworkFailure` and
/// `PermissionDenied` included. Without this the table holds for half the paths
/// and the other half lands on the dashboard with nobody having asked for it.
library;

import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/privacy.dart';
import 'package:pocketbase/pocketbase.dart' show ClientException;
import 'package:sentry_flutter/sentry_flutter.dart';

/// Decides whether [event] goes out, and scrubs what does.
///
/// Three things happen here, and each has its own reason:
///
/// - **an expected failure is dropped** — business rules working are not
///   defects, and a spike in them is a usability signal that belongs in the
///   funnel;
/// - **`request.url` becomes the route pattern** — the real URL carries slug,
///   year, the record id in the path (for an invite, the code itself) and the
///   `filter` in the query;
/// - **`request.headers` are wiped** — they carry the session token;
/// - **a `ClientException` loses its text** — its `toString()` carries the URL
///   and the response body, and Sentry uses it as the exception `value`; it
///   becomes `ClientException(statusCode: <n>)`.
SentryEvent? filterEvent(SentryEvent event, {required String screen}) {
  if (_isExpected(event.throwable)) return null;

  final throwable = event.throwable;
  if (throwable is ClientException) {
    if (mapPocketBaseError(throwable) is! UnexpectedException) return null;
    for (final exception in event.exceptions ?? const <SentryException>[]) {
      exception.value = 'ClientException(statusCode: ${throwable.statusCode})';
    }
  }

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
    // `data` is left out on purpose: it is the PocketBase write body.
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
/// stakes are real — a PocketBase URL carries the record id — for an invite, the code itself —
/// in the path, and the filter in the query, and a click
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
