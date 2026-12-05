import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

const String _iPhoneMarker = 'iPhone';
const String _androidMarker = 'Android';
const String _mobileMarker = 'Mobile';

/// Reads the kind of device from the browser user agent.
// REQ-040
DeviceKind deviceKindFromUserAgent(String userAgent) {
  if (userAgent.contains(_iPhoneMarker)) return DeviceKind.iPhone;
  // Android tablets do not send the mobile marker.
  if (userAgent.contains(_androidMarker) && userAgent.contains(_mobileMarker)) return DeviceKind.androidPhone;
  return DeviceKind.other;
}
