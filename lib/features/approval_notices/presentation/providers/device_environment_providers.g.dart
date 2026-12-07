// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'device_environment_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device the app is running on; overridden in tests.

@ProviderFor(deviceEnvironment)
final deviceEnvironmentProvider = DeviceEnvironmentProvider._();

/// The device the app is running on; overridden in tests.

final class DeviceEnvironmentProvider
    extends
        $FunctionalProvider<
          DeviceEnvironment,
          DeviceEnvironment,
          DeviceEnvironment
        >
    with $Provider<DeviceEnvironment> {
  /// The device the app is running on; overridden in tests.
  DeviceEnvironmentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceEnvironmentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceEnvironmentHash();

  @$internal
  @override
  $ProviderElement<DeviceEnvironment> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceEnvironment create(Ref ref) {
    return deviceEnvironment(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceEnvironment value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceEnvironment>(value),
    );
  }
}

String _$deviceEnvironmentHash() => r'debd38e56dfd03b7e9d70a3ba0dbfaf2b40f370e';
