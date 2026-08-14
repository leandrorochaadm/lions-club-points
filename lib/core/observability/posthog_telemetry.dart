/// Funnels, retention and Web Vitals. No effect off the web.
library;

export 'posthog_telemetry_stub.dart' if (dart.library.js_interop) 'posthog_telemetry_web.dart';
