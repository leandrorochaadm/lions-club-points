import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/posthog_telemetry.dart';
import 'package:lions_club_points/core/observability/sentry_telemetry.dart';

/// Exercises [SentryTelemetry] **without** `Sentry.init`.
///
/// The SDK degrades in silence when it was not initialized, and that is what
/// makes this test possible with no network at all.
///
/// It exists for **coverage**: the file runs on the VM, lands in the `lcov`
/// report, and without a test it is pure uncovered lines. It is a facade by
/// nature, and that is accepted — what it protects is the CI. The logic lives
/// in `sentry_policy.dart`, which has a test of its own.
void main() {
  group('SentryTelemetry with no init', () {
    late SentryTelemetry telemetry;

    setUp(() => telemetry = SentryTelemetry());

    test('setScreen keeps the pattern and does not throw', () {
      expect(() => telemetry.setScreen('/clube/participacoes'), returnsNormally);
      expect(telemetry.currentScreen, '/clube/participacoes');
    });

    test('captureError returns without an error, and carries the screen tag', () {
      // The tag is the only legible one on the web — `runtimeType` is minified
      // by dart2js like everything else, so what names the place is the
      // symbolicated stack and what filters the dashboard is this.
      telemetry.setScreen('/clube/participacoes/nova');

      expect(() => telemetry.captureError(StateError('boom'), StackTrace.current), returnsNormally);
      expect(() => telemetry.captureError('boom', null), returnsNormally);
      expect(SentryTelemetry.screenTag, 'screen');
      expect(telemetry.currentScreen, '/clube/participacoes/nova');
    });

    test('track does nothing — a funnel is not Sentry business', () {
      expect(() => telemetry.track(AppEvent.participationSaved), returnsNormally);
    });

    test('identify does nothing — who the person is belongs to PostHog', () {
      expect(() => telemetry.identify('uuid', clubId: 'club-uuid'), returnsNormally);
    });
  });

  group('PostHogTelemetry off the web', () {
    // The stub is what the VM compiles, so `lcov` sees it and charges for its
    // lines. Same reason as the group above: this protects the CI.
    late PostHogTelemetry telemetry;

    setUp(() => telemetry = PostHogTelemetry());

    test('it is not supported, so the provider never builds one', () {
      // The provider asks `isSupported`, a compile-time answer: asking
      // `isAvailable` there would read the script's state on the first frame,
      // before the CDN answered, and drop PostHog for the whole session.
      expect(PostHogTelemetry.isSupported, isFalse);
      expect(PostHogTelemetry.isAvailable, isFalse);
    });

    test('every call is a no-op', () {
      expect(() => telemetry.setScreen('/clube'), returnsNormally);
      expect(() => telemetry.track(AppEvent.linkCopied), returnsNormally);
      expect(() => telemetry.identify(null), returnsNormally);
      expect(() => telemetry.captureError('boom', null), returnsNormally);
      expect(telemetry.currentScreen, '/clube');
    });
  });
}
