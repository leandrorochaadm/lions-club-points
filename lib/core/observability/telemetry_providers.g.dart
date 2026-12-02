// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'telemetry_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's single [Telemetry].
///
/// It is assembled from what is actually available, and the empty case is the
/// normal one: with no `SENTRY_DSN` and no posthog-js loaded — `flutter run`,
/// `tool/run.sh` and `flutter test` — the list comes out empty and a
/// [NoopTelemetry] answers. **That is why no test needs an override to stay off
/// the network.**

@ProviderFor(telemetry)
final telemetryProvider = TelemetryProvider._();

/// The app's single [Telemetry].
///
/// It is assembled from what is actually available, and the empty case is the
/// normal one: with no `SENTRY_DSN` and no posthog-js loaded — `flutter run`,
/// `tool/run.sh` and `flutter test` — the list comes out empty and a
/// [NoopTelemetry] answers. **That is why no test needs an override to stay off
/// the network.**

final class TelemetryProvider extends $FunctionalProvider<Telemetry, Telemetry, Telemetry> with $Provider<Telemetry> {
  /// The app's single [Telemetry].
  ///
  /// It is assembled from what is actually available, and the empty case is the
  /// normal one: with no `SENTRY_DSN` and no posthog-js loaded — `flutter run`,
  /// `tool/run.sh` and `flutter test` — the list comes out empty and a
  /// [NoopTelemetry] answers. **That is why no test needs an override to stay off
  /// the network.**
  TelemetryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'telemetryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$telemetryHash();

  @$internal
  @override
  $ProviderElement<Telemetry> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  Telemetry create(Ref ref) {
    return telemetry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Telemetry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Telemetry>(value),
    );
  }
}

String _$telemetryHash() => r'b4df17a7d5db355f72c280707185bdf62a46130d';

/// Stopwatch behind the `duration_ms` of the funnels.
///
/// It is kept alive because it spans screens: the club sign-up funnel starts on
/// one page and ends on another.

@ProviderFor(funnelTimer)
final funnelTimerProvider = FunnelTimerProvider._();

/// Stopwatch behind the `duration_ms` of the funnels.
///
/// It is kept alive because it spans screens: the club sign-up funnel starts on
/// one page and ends on another.

final class FunnelTimerProvider extends $FunctionalProvider<FunnelTimer, FunnelTimer, FunnelTimer>
    with $Provider<FunnelTimer> {
  /// Stopwatch behind the `duration_ms` of the funnels.
  ///
  /// It is kept alive because it spans screens: the club sign-up funnel starts on
  /// one page and ends on another.
  FunnelTimerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'funnelTimerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$funnelTimerHash();

  @$internal
  @override
  $ProviderElement<FunnelTimer> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  FunnelTimer create(Ref ref) {
    return funnelTimer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FunnelTimer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FunnelTimer>(value),
    );
  }
}

String _$funnelTimerHash() => r'56d725ed9aa680ccf40d0ea4dc0d1e7b9736a0e5';

/// Keeps the person bound to their events across sign-in and sign-out.
///
/// **Someone has to watch this provider or it does not exist.** In Riverpod a
/// provider is only created once observed: written and never watched, it never
/// runs, `identify` is never called, and retention stays empty *with no error
/// at all* — the worst failure mode of this feature, because the dashboard
/// keeps filling with anonymous events and looks healthy. Who watches it is
/// `LionsClubPointsApp.build`, the one widget alive for the whole session.
/// **In the demo nobody is identified**, and that one line is what keeps funnel
/// E alive: `DemoAuthRepository.currentUserId` is a fixed string and the demo
/// opens already signed in, so every visitor would collapse into a single
/// person with 100% retention.
///
/// Without `reset` on sign-out, the two accounts sharing the club's computer —
/// the president's and the secretary's — collapse the same way.

@ProviderFor(telemetryIdentitySync)
final telemetryIdentitySyncProvider = TelemetryIdentitySyncProvider._();

/// Keeps the person bound to their events across sign-in and sign-out.
///
/// **Someone has to watch this provider or it does not exist.** In Riverpod a
/// provider is only created once observed: written and never watched, it never
/// runs, `identify` is never called, and retention stays empty *with no error
/// at all* — the worst failure mode of this feature, because the dashboard
/// keeps filling with anonymous events and looks healthy. Who watches it is
/// `LionsClubPointsApp.build`, the one widget alive for the whole session.
/// **In the demo nobody is identified**, and that one line is what keeps funnel
/// E alive: `DemoAuthRepository.currentUserId` is a fixed string and the demo
/// opens already signed in, so every visitor would collapse into a single
/// person with 100% retention.
///
/// Without `reset` on sign-out, the two accounts sharing the club's computer —
/// the president's and the secretary's — collapse the same way.

final class TelemetryIdentitySyncProvider extends $FunctionalProvider<void, void, void> with $Provider<void> {
  /// Keeps the person bound to their events across sign-in and sign-out.
  ///
  /// **Someone has to watch this provider or it does not exist.** In Riverpod a
  /// provider is only created once observed: written and never watched, it never
  /// runs, `identify` is never called, and retention stays empty *with no error
  /// at all* — the worst failure mode of this feature, because the dashboard
  /// keeps filling with anonymous events and looks healthy. Who watches it is
  /// `LionsClubPointsApp.build`, the one widget alive for the whole session.
  /// **In the demo nobody is identified**, and that one line is what keeps funnel
  /// E alive: `DemoAuthRepository.currentUserId` is a fixed string and the demo
  /// opens already signed in, so every visitor would collapse into a single
  /// person with 100% retention.
  ///
  /// Without `reset` on sign-out, the two accounts sharing the club's computer —
  /// the president's and the secretary's — collapse the same way.
  TelemetryIdentitySyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'telemetryIdentitySyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$telemetryIdentitySyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return telemetryIdentitySync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$telemetryIdentitySyncHash() => r'0a4b00cdd2fab356135e4c721c70a3f0275d33c5';
