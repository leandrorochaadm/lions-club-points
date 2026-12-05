import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'device_environment_providers.g.dart';

/// The device the app is running on; overridden in tests.
@Riverpod(keepAlive: true)
DeviceEnvironment deviceEnvironment(Ref ref) => DeviceEnvironment();
