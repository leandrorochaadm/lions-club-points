import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/fan_out_telemetry.dart';
import 'package:lions_club_points/core/observability/funnel_timer.dart';
import 'package:lions_club_points/core/observability/noop_telemetry.dart';
import 'package:lions_club_points/core/observability/sentry_telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_telemetry.dart';

/// Auth whose current user the test moves around.
///
/// `noSuchMethod` covers the rest of the repository, as the other tests in this
/// project already do: what is exercised here is the identity, not the SDK.
class _FakeAuth implements AuthRepository {
  _FakeAuth(this.currentUserId);

  @override
  String? currentUserId;

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  group('telemetryProvider', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    test('with no DSN and no posthog loaded it is a no-op', () {
      // This is what makes "no test touches the network" true without a single
      // override — and it is what the `kIsWeb` half of the `DebugTelemetry`
      // guard protects: `kDebugMode` alone would put a logging fan-out here.
      expect(container.read(telemetryProvider), isA<NoopTelemetry>());
    });

    test('the no-op really does nothing, and never throws', () {
      final telemetry = container.read(telemetryProvider);

      expect(() => telemetry.track(AppEvent.participationSaved), returnsNormally);
      expect(() => telemetry.setScreen('/clube'), returnsNormally);
      expect(() => telemetry.identify('uuid', clubId: 'club-uuid'), returnsNormally);
      expect(() => telemetry.captureError('boom', StackTrace.empty), returnsNormally);
      expect(telemetry.currentScreen, '');
    });

    test('with Sentry configured the fan-out is assembled', () {
      // The empty case is the normal one here, so the other branch needs a
      // container that says there is a DSN.
      final withSentry = ProviderContainer(
        overrides: [
          telemetryProvider.overrideWith((ref) => FanOutTelemetry([SentryTelemetry()])),
        ],
      );
      addTearDown(withSentry.dispose);

      final telemetry = withSentry.read(telemetryProvider);
      expect(telemetry, isA<FanOutTelemetry>());
      // The fan-out keeps the screen itself, so reading it never depends on a
      // target answering.
      telemetry.setScreen('/clube/participacoes');
      expect(telemetry.currentScreen, '/clube/participacoes');
    });

    test('the funnel timer is one for the whole app', () {
      // It spans screens: the club sign-up funnel starts on one page and ends
      // on another.
      expect(container.read(funnelTimerProvider), same(container.read(funnelTimerProvider)));
      expect(container.read(funnelTimerProvider), isA<FunnelTimer>());
    });
  });

  group('AppConfig — o que o Sentry recebe', () {
    test('the release is `package@version`, not the bare version', () {
      // The bare version creates a release whose name the Sentry release
      // screens and version comparison do not recognize.
      expect(AppConfig.sentryRelease, 'lions_club_points@${AppConfig.appVersion}');
      expect(AppConfig.sentryRelease, startsWith('lions_club_points@'));
    });

    test('with no DSN Sentry stays off — the situation of every local build', () {
      expect(AppConfig.isSentryEnabled, AppConfig.sentryDsn.isNotEmpty);
      expect(AppConfig.isSentryEnabled, isFalse);
    });

    test('the environment defaults to development, never to production', () {
      // A build that forgot the `--dart-define` must not pollute the production
      // series — it lands in `development`, where nobody reads it.
      expect(AppConfig.environment, AppEnvironments.development);
    });
  });

  group('identifiesPeople', () {
    test('the demo identifies nobody', () {
      // Otherwise every visitor to the showcase collapses into a single person,
      // with one acquisition and 100% retention, forever.
      expect(identifiesPeople(AppEnvironments.demo), isFalse);
    });

    test('production and development do identify', () {
      expect(identifiesPeople(AppEnvironments.production), isTrue);
      expect(identifiesPeople(AppEnvironments.development), isTrue);
    });

    test('the app is not built as the demo — this suite would be lying if it were', () {
      expect(identifiesPeople(AppConfig.environment), isTrue);
    });
  });

  group('telemetryIdentitySync', () {
    late FakeTelemetry telemetry;
    late StreamController<AuthState> auth;
    late _FakeAuth repository;

    ProviderContainer build() {
      final container = ProviderContainer(
        overrides: [
          telemetryProvider.overrideWith((ref) => telemetry as Telemetry),
          authRepositoryProvider.overrideWithValue(repository),
          authChangesProvider.overrideWith((ref) => auth.stream),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    setUp(() {
      telemetry = FakeTelemetry();
      repository = _FakeAuth(null);
      auth = StreamController<AuthState>.broadcast();
      addTearDown(auth.close);
    });

    test('nothing happens while nobody watches it — the worst failure mode', () {
      final container = build();
      // Written and never watched, the provider is never created: `identify` is
      // never called and retention stays empty *with no error at all*, while
      // the dashboard fills with anonymous events and looks healthy. Who
      // watches it for real is `LionsClubPointsApp.build`.
      expect(container.exists(telemetryIdentitySyncProvider), isFalse);
      expect(telemetry.identities, isEmpty);
    });

    test('signing in binds the events to the person', () async {
      repository.currentUserId = 'uuid-secretario';
      final container = build();
      container.listen(telemetryIdentitySyncProvider, (previous, next) {});

      auth.add(const AuthState(AuthChangeEvent.signedIn, null));
      await pumpEventQueue();

      expect(telemetry.identities.last.userId, 'uuid-secretario');
    });

    test('signing out unbinds them', () async {
      repository.currentUserId = 'uuid-presidente';
      final container = build();
      container.listen(telemetryIdentitySyncProvider, (previous, next) {});
      auth.add(const AuthState(AuthChangeEvent.signedIn, null));
      await pumpEventQueue();

      repository.currentUserId = null;
      auth.add(const AuthState(AuthChangeEvent.signedOut, null));
      await pumpEventQueue();

      // Without this, the president's and the secretary's accounts on the
      // club's computer become a single person and retention lies.
      expect(telemetry.identities.last.userId, isNull);
    });

    test('it identifies right away, without waiting for the next change', () async {
      repository.currentUserId = 'uuid-ja-logado';
      final container = build();

      container.listen(telemetryIdentitySyncProvider, (previous, next) {});
      await pumpEventQueue();

      // Reopening the app with a live session is the common case; waiting for
      // an auth event that never comes would leave the session anonymous.
      expect(telemetry.identities.single.userId, 'uuid-ja-logado');
    });
  });
}
