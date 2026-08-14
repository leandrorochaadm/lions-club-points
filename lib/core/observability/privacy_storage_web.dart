import 'package:lions_club_points/core/observability/privacy.dart';
import 'package:web/web.dart' as web;

/// The stored opt-out value, or `null` when metrics are on.
///
/// **Writes while reading** when the parameter is in the URL: whoever opened
/// with `?no-metrics=1` wants the effect on the next loads too, and the link
/// travels without the parameter. The write is idempotent — the `index.html`
/// snippet does the same thing earlier, and doing it twice changes nothing.
String? readOptOut() {
  if (Uri.base.queryParameters.containsKey(kOptOutKey)) writeOptOut();
  return web.window.localStorage.getItem(kOptOutKey);
}

/// Turns metrics off for this browser, for good.
void writeOptOut() => web.window.localStorage.setItem(kOptOutKey, '1');
