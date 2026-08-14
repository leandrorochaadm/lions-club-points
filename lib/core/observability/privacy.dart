/// Privacy rules — **pure functions only**, so they run on the test VM.
///
/// Nothing here imports `package:web`: reading and writing `localStorage` lives
/// in the conditional pair `privacy_storage.dart`, and that is what makes the
/// decision testable with no stub at all.
library;

/// Query parameter and `localStorage` key that turns both tools off.
const String kOptOutKey = 'no-metrics';

/// Reduces a URL to what may leave the browser.
///
/// Returns `origin` plus the given [pattern], **with no query and no
/// fragment**: the query carries the invite code (`?convite=LIONS-...`), which
/// is a credential, and the real path carries slug, year and member uuid.
///
/// With an empty [pattern] — no screen seen yet — the bare origin goes out. The
/// safe mode is the default: forgetting leaks *less* information, never more.
/// A URL without an origin — `file:` under `flutter test`, or none at all —
/// comes out as the bare [pattern]: less information, never more.
String scrubUri(Uri url, {String pattern = ''}) {
  if (url.scheme != 'http' && url.scheme != 'https') return pattern;
  return '${url.origin}$pattern';
}

/// `true` when metrics are turned off for this browser.
///
/// Decides from what it receives — [stored] is the `localStorage` value, [url]
/// is usually `Uri.base` — which is what makes it testable on both targets.
///
/// `?no-metrics=1` in the URL takes effect right away, without waiting for the
/// write to happen: whoever typed the parameter wants the effect on this load.
bool optedOut({required String? stored, required Uri url}) =>
    stored != null || url.queryParameters.containsKey(kOptOutKey);
