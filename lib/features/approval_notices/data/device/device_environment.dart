/// Single import point for the device information; outside the web the device is unknown.
library;

export 'device_environment_stub.dart' if (dart.library.js_interop) 'device_environment_web.dart';
