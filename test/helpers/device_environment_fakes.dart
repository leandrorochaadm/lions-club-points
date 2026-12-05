import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

/// A fixed device for widget tests; counts how often the install guide is marked as seen.
class FakeDeviceEnvironment implements DeviceEnvironment {
  FakeDeviceEnvironment({this.kind = DeviceKind.other, this.isStandalone = false, this.installGuideSeen = false});

  @override
  DeviceKind kind;

  @override
  bool isStandalone;

  @override
  bool installGuideSeen;

  int markSeenCalls = 0;

  @override
  void markInstallGuideSeen() {
    markSeenCalls++;
    installGuideSeen = true;
  }
}
