/// Bridge between layers that cannot see each other.
///
/// Two library-level variables, filled in by `main.dart` and by the route
/// observer. They are what lets `RemoteDataSource.run()` report an error
/// without importing Sentry or Riverpod — the data layer stays unaware of
/// telemetry — and what gives `beforeSend` the current screen without needing a
/// container.
library;

/// Reports an **unexpected** failure, carrying the SDK's original stack trace.
///
/// Null until Sentry has been initialized, which is the case for `flutter test`
/// and for every build without a DSN.
void Function(Object error, StackTrace stack)? reportUnexpected;

/// Route pattern currently in view (`/c/:slug/:ano`). **Never the real URL.**
String currentScreen = '';
