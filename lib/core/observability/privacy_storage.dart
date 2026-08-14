/// Reads and writes the opt-out. Off the web there is nowhere to store it.
library;

export 'privacy_storage_stub.dart' if (dart.library.js_interop) 'privacy_storage_web.dart';
