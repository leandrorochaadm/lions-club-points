/// Single import point for the seen approved attendances; outside the web they live only in memory.
library;

export 'seen_approval_store_stub.dart' if (dart.library.js_interop) 'seen_approval_store_web.dart';
