import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

/// Decides whether the "add to home screen" guide is shown.
abstract final class InstallGuidePolicy {
  // REQ-040: only on the first entry on an iPhone that has not opened the app from the home screen.
  static bool shouldShow({required DeviceKind device, required bool isStandalone, required bool alreadySeen}) =>
      device == DeviceKind.iPhone && !isStandalone && !alreadySeen;
}
