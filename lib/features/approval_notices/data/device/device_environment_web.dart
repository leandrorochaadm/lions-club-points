import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:lions_club_points/features/approval_notices/data/device/device_kind_parser.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:web/web.dart' as web;

/// Device information read from the browser; the marks are kept on the device.
class DeviceEnvironment {
  DeviceEnvironment();

  static const String _seenKey = 'iphone-install-guide-seen';
  static const String _seenValue = '1';
  static const String _standaloneQuery = '(display-mode: standalone)';
  static const String _standaloneProperty = 'standalone';

  DeviceKind get kind => deviceKindFromUserAgent(web.window.navigator.userAgent);

  bool get isStandalone => web.window.matchMedia(_standaloneQuery).matches || _isSafariStandalone;

  // Only Safari has `navigator.standalone`, and the `web` package does not declare it.
  bool get _isSafariStandalone =>
      (web.window.navigator as JSObject).getProperty<JSBoolean?>(_standaloneProperty.toJS)?.toDart ?? false;

  bool get installGuideSeen => web.window.localStorage.getItem(_seenKey) != null;

  void markInstallGuideSeen() => web.window.localStorage.setItem(_seenKey, _seenValue);
}
