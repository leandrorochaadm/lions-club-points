import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/fan_out_telemetry.dart';
import 'package:lions_club_points/core/observability/noop_telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';

/// Records what it received. The one that comes after the throwing target.
class _Recorder extends BaseTelemetry {
  final List<AppEvent> events = [];
  final List<String> screens = [];
  final List<Object> errors = [];
  final List<String?> identities = [];

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) => events.add(event);

  @override
  void captureError(Object error, StackTrace? stack) => errors.add(error);

  @override
  void identify(String? userId, {String? clubId}) => identities.add(userId);

  @override
  void onScreen(String routePattern, Map<String, Object?> props) => screens.add(routePattern);
}

/// Throws on every call — the implementation whose failure must stay put.
class _Broken implements Telemetry {
  @override
  String get currentScreen => throw StateError('broken');

  @override
  void track(AppEvent event, {Map<String, Object?> props = const {}}) => throw StateError('broken');

  @override
  void captureError(Object error, StackTrace? stack) => throw StateError('broken');

  @override
  void identify(String? userId, {String? clubId}) => throw StateError('broken');

  @override
  void setScreen(String routePattern, {Map<String, Object?> props = const {}}) => throw StateError('broken');
}

void main() {
  group('FanOutTelemetry', () {
    late _Recorder recorder;
    late FanOutTelemetry telemetry;

    setUp(() {
      recorder = _Recorder();
      telemetry = FanOutTelemetry([_Broken(), recorder]);
    });

    test('an implementation that throws does not stop the other from receiving', () {
      telemetry.track(AppEvent.participationSaved);
      telemetry.setScreen('/clube/participacoes/nova');
      telemetry.captureError('boom', StackTrace.empty);
      telemetry.identify('uuid');

      expect(recorder.events, [AppEvent.participationSaved]);
      expect(recorder.screens, ['/clube/participacoes/nova']);
      expect(recorder.errors, ['boom']);
      expect(recorder.identities, ['uuid']);
    });

    test('nothing propagates to the caller', () {
      // Telemetry never takes the secretary's screen down in the middle of a
      // meeting: every error dies inside the fan-out.
      expect(() => telemetry.track(AppEvent.linkCopied), returnsNormally);
      expect(() => telemetry.setScreen('/clube'), returnsNormally);
      expect(() => telemetry.captureError('boom', null), returnsNormally);
      expect(() => telemetry.identify(null), returnsNormally);
    });

    test('the current screen comes from whichever target holds one', () {
      telemetry.setScreen('/clube/participacoes');

      expect(telemetry.currentScreen, '/clube/participacoes');
    });

    test('with no screen seen yet the current screen is empty', () {
      expect(FanOutTelemetry([const NoopTelemetry()]).currentScreen, '');
      expect(FanOutTelemetry([]).currentScreen, '');
    });
  });
}
