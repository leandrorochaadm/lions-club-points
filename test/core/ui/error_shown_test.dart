import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';

import '../../helpers/fake_telemetry.dart';
import '../../helpers/pump_app.dart';

/// Holds a state the test can change, so the child really transitions.
class _Host extends StatefulWidget {
  const _Host({required this.builder, required this.initial});

  final Widget Function(AsyncValue<void> state) builder;
  final AsyncValue<void> initial;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late AsyncValue<void> state = widget.initial;

  void moveTo(AsyncValue<void> next) => setState(() => state = next);

  @override
  Widget build(BuildContext context) => Scaffold(body: widget.builder(state));
}

void main() {
  late FakeTelemetry telemetry;
  late ProviderContainer container;

  setUp(() {
    telemetry = FakeTelemetry();
    container = ProviderContainer(
      overrides: [telemetryProvider.overrideWith((ref) => telemetry as Telemetry)],
    );
  });

  group('AsyncView — the failure the user saw, on reading', () {
    Widget host(AsyncValue<void> initial) => _Host(
      initial: initial,
      builder: (state) => AsyncView<void>(value: state, data: (_) => const SizedBox.shrink()),
    );

    testWidgets('emits once on the transition into AsyncError', (tester) async {
      await pumpApp(tester, host(const AsyncLoading<void>()), container: container);
      expect(telemetry.countOf(AppEvent.errorShown), 0);

      tester.state<_HostState>(find.byType(_Host)).moveTo(const AsyncError(PermissionDenied(), StackTrace.empty));
      await tester.pumpAndSettle();

      expect(telemetry.countOf(AppEvent.errorShown), 1);
      expect(
        telemetry.of(AppEvent.errorShown).single.props[EventProps.reason],
        'expected:permission_denied',
      );
    });

    testWidgets('extra frames and parent rebuilds do not raise the count', (tester) async {
      await pumpApp(tester, host(const AsyncError(NetworkFailure(), StackTrace.empty)), container: container);
      await tester.pumpAndSettle();

      // Measured from `build`, this number would count scroll frames and theme
      // changes rather than failures.
      final host2 = tester.state<_HostState>(find.byType(_Host));
      for (var frame = 0; frame < 5; frame++) {
        host2.moveTo(const AsyncError(NetworkFailure(), StackTrace.empty));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(telemetry.countOf(AppEvent.errorShown), 1);
    });

    testWidgets('a failure of another kind after the first one is a new event', (tester) async {
      await pumpApp(tester, host(const AsyncError(NetworkFailure(), StackTrace.empty)), container: container);
      await tester.pumpAndSettle();

      tester.state<_HostState>(find.byType(_Host)).moveTo(const AsyncError(UnexpectedFailure(), StackTrace.empty));
      await tester.pumpAndSettle();

      expect(telemetry.countOf(AppEvent.errorShown), 2);
      expect(
        telemetry.of(AppEvent.errorShown).map((e) => e.props[EventProps.reason]),
        ['network', 'unexpected'],
      );
    });

    testWidgets('the current screen goes with the event', (tester) async {
      telemetry.setScreen('/clube/participacoes');
      await pumpApp(tester, host(const AsyncError(NotFound(), StackTrace.empty)), container: container);
      await tester.pumpAndSettle();

      expect(
        telemetry.of(AppEvent.errorShown).single.props[EventProps.screen],
        '/clube/participacoes',
      );
    });
  });

  group('SubmitBar — the failure the user saw, on writing', () {
    Widget host(AsyncValue<void> initial) => _Host(
      initial: initial,
      builder: (state) => SubmitBar(
        label: 'Salvar',
        state: state,
        onSubmit: () async => true,
      ),
    );

    testWidgets('a failed submit emits once, with the reason', (tester) async {
      await pumpApp(tester, host(const AsyncData<void>(null)), container: container);
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      tester.state<_HostState>(find.byType(_Host)).moveTo(const AsyncError(YearClosed('2026-2027'), StackTrace.empty));
      await tester.pumpAndSettle();

      expect(telemetry.countOf(AppEvent.errorShown), 1);
      expect(
        telemetry.of(AppEvent.errorShown).single.props[EventProps.reason],
        'expected:year_closed',
      );
    });

    testWidgets('rebuilding on the same failure does not emit again', (tester) async {
      await pumpApp(tester, host(const AsyncData<void>(null)), container: container);
      await tester.tap(find.text('Salvar'));
      await tester.pump();
      final host2 = tester.state<_HostState>(find.byType(_Host));
      host2.moveTo(const AsyncError(NetworkFailure(), StackTrace.empty));
      await tester.pumpAndSettle();

      for (var frame = 0; frame < 5; frame++) {
        host2.moveTo(const AsyncError(NetworkFailure(), StackTrace.empty));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(telemetry.countOf(AppEvent.errorShown), 1);
    });
  });
}
