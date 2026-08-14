/// Off the web there is no `localStorage` — and no opt-out to store.
///
/// Nothing is measured under `flutter test` or `flutter run` anyway: with no
/// DSN and no posthog-js loaded, telemetry is already a no-op.
String? readOptOut() => null;

/// No effect off the web.
void writeOptOut() {}
