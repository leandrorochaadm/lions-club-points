import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

/// Device information outside the web: unknown device, and the marks live only in memory.
class DeviceEnvironment {
  DeviceEnvironment();

  bool _installGuideSeen = false;

  DeviceKind get kind => DeviceKind.other;

  bool get isStandalone => false;

  bool get installGuideSeen => _installGuideSeen;

  void markInstallGuideSeen() => _installGuideSeen = true;
}
