import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/debug_telemetry.dart';
import 'package:lions_club_points/core/observability/event_props.dart';

void main() {
  group('DebugTelemetry', () {
    late DebugTelemetry telemetry;

    setUp(() => telemetry = DebugTelemetry());

    test('records the screen it was told about', () {
      telemetry.setScreen('/clube/participacoes/nova');

      expect(telemetry.currentScreen, '/clube/participacoes/nova');
    });

    test('the current screen goes into every event', () {
      telemetry.setScreen('/clube/participacoes/nova');

      expect(
        telemetry.withScreen({EventProps.count: 23}),
        {EventProps.count: 23, EventProps.screen: '/clube/participacoes/nova'},
      );
    });

    test('does not throw with empty props, nor on the other calls', () {
      expect(() => telemetry.track(AppEvent.participationSaved), returnsNormally);
      expect(() => telemetry.identify('uuid', clubId: 'club-uuid'), returnsNormally);
      expect(() => telemetry.captureError('boom', StackTrace.empty), returnsNormally);
    });
  });
}
