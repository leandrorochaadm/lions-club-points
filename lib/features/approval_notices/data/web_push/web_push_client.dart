/// Single import point for the Web Push of the browser; outside the web there is none.
library;

export 'web_push_client_stub.dart' if (dart.library.js_interop) 'web_push_client_web.dart';
