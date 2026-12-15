import 'package:flutter/foundation.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/observability/debug_telemetry.dart';
import 'package:lions_club_points/core/observability/fan_out_telemetry.dart';
import 'package:lions_club_points/core/observability/funnel_timer.dart';
import 'package:lions_club_points/core/observability/noop_telemetry.dart';
import 'package:lions_club_points/core/observability/posthog_telemetry.dart';
import 'package:lions_club_points/core/observability/sentry_telemetry.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'telemetry_providers.g.dart';

/// The app's single [Telemetry].
///
/// It is assembled from what is actually available, and the empty case is the
/// normal one: with no `SENTRY_DSN` and no posthog-js loaded — `flutter run`,
/// `tool/run.sh` and `flutter test` — the list comes out empty and a
/// [NoopTelemetry] answers. **That is why no test needs an override to stay off
/// the network.**
@Riverpod(keepAlive: true)
Telemetry telemetry(Ref ref) {
  final targets = <Telemetry>[
    // Who knows whether there is PostHog is the browser: the Dart side holds
    // neither key nor host.
    //
    // **`isSupported`, not `isAvailable`.** This provider is `keepAlive` and is
    // built on the first frame, while posthog-js is still being fetched from
    // the CDN — a runtime check here would answer "no" on every cold load and
    // drop PostHog for the whole session, with nothing to re-check it later.
    // Whether the script actually arrived is decided call by call, inside the
    // implementation.
    if (PostHogTelemetry.isSupported) PostHogTelemetry(),
    if (AppConfig.isSentryEnabled) SentryTelemetry(),
    // Local log, debug only. `kIsWeb` is the half of the guard that keeps the
    // test suite on `NoopTelemetry`: `kDebugMode` alone is true under
    // `flutter test` as well.
    if (kDebugMode && kIsWeb) DebugTelemetry(),
  ];

  if (targets.isEmpty) return const NoopTelemetry();
  return FanOutTelemetry(targets);
}

/// Stopwatch behind the `duration_ms` of the funnels.
///
/// It is kept alive because it spans screens: the club sign-up funnel starts on
/// one page and ends on another.
@Riverpod(keepAlive: true)
FunnelTimer funnelTimer(Ref ref) => FunnelTimer();

/// Keeps the person bound to their events across sign-in and sign-out.
///
/// **Someone has to watch this provider or it does not exist.** In Riverpod a
/// provider is only created once observed: written and never watched, it never
/// runs, `identify` is never called, and retention stays empty *with no error
/// at all* — the worst failure mode of this feature, because the dashboard
/// keeps filling with anonymous events and looks healthy. Who watches it is
/// `LionsClubPointsApp.build`, the one widget alive for the whole session.
///
/// Without `reset` on sign-out, the two accounts sharing the club's computer —
/// the president's and the secretary's — collapse the same way.
@Riverpod(keepAlive: true)
void telemetryIdentitySync(Ref ref) {
  final telemetry = ref.watch(telemetryProvider);
  ref.listen(authChangesProvider, (previous, next) {
    final userId = ref.read(authRepositoryProvider).currentUserId;
    telemetry.identify(userId);
  }, fireImmediately: true);
}
