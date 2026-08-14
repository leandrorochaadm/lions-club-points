import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart' as hooks;
import 'package:lions_club_points/core/observability/telemetry_route_observer.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

import '../../helpers/fake_telemetry.dart';

/// A router with the real paths and stand-in screens: what is under test is the
/// pattern that comes out, not what is drawn.
GoRouter buildRouter() => GoRouter(
  initialLocation: Routes.home,
  routes: [
    GoRoute(path: Routes.home, builder: (context, state) => const Placeholder()),
    GoRoute(
      path: Routes.publicRanking,
      builder: (context, state) => const Placeholder(),
      routes: [
        GoRoute(
          path: Routes.relativeTo(Routes.publicRanking, Routes.publicStatement),
          builder: (context, state) => const Placeholder(),
        ),
      ],
    ),
    GoRoute(path: Routes.activities, builder: (context, state) => const Placeholder()),
  ],
  errorBuilder: (context, state) => const Placeholder(),
);

void main() {
  late FakeTelemetry telemetry;
  late GoRouter router;
  late TelemetryRouteObserver observer;

  setUp(() {
    telemetry = FakeTelemetry();
    router = buildRouter();
    observer = TelemetryRouteObserver(
      router: router,
      telemetry: telemetry,
      isSignedIn: () => false,
    );
    addTearDown(observer.dispose);
    addTearDown(router.dispose);
  });

  /// Mounts the router so navigation actually runs.
  Future<void> pumpRouter(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    observer.start();
    await tester.pumpAndSettle();
  }

  testWidgets('the real URL becomes the route pattern, with no id leaking', (tester) async {
    await pumpRouter(tester);

    router.go('/c/modelo-7k2m/2026-2027/associado/9f3a-4c11-uuid');
    await tester.pumpAndSettle();

    expect(telemetry.screens.last, Routes.publicStatement);
    expect(telemetry.screens.join(), isNot(contains('modelo-7k2m')));
    expect(telemetry.screens.join(), isNot(contains('9f3a')));
    expect(telemetry.screens.join(), isNot(contains('2026-2027')));
  });

  testWidgets('going back records the screen that stayed, not the one that left', (tester) async {
    await pumpRouter(tester);
    router.go('/c/modelo-7k2m/2026-2027');
    await tester.pumpAndSettle();
    unawaited(router.push('/c/modelo-7k2m/2026-2027/associado/uuid-1'));
    await tester.pumpAndSettle();

    router.pop();
    await tester.pumpAndSettle();

    expect(telemetry.screens.last, Routes.publicRanking);
  });

  testWidgets('a repeated notification does not produce two pageviews', (tester) async {
    await pumpRouter(tester);
    router.go('/clube/participacoes');
    await tester.pumpAndSettle();
    final before = telemetry.screens.length;

    // The delegate notifies more than once for the same navigation.
    router.routerDelegate.notifyListeners();
    router.routerDelegate.notifyListeners();
    await tester.pumpAndSettle();

    expect(telemetry.screens.length, before);
  });

  testWidgets('an address that matches nothing becomes /not-found', (tester) async {
    await pumpRouter(tester);

    router.go('/endereco-que-nao-existe');
    await tester.pumpAndSettle();

    expect(telemetry.screens.last, kNotFoundScreen);
  });

  testWidgets('every emitted pattern exists in Routes.all', (tester) async {
    await pumpRouter(tester);
    router.go('/c/modelo-7k2m/2026-2027');
    await tester.pumpAndSettle();
    router.go('/c/modelo-7k2m/2026-2027/associado/uuid-1');
    await tester.pumpAndSettle();
    router.go('/clube/participacoes');
    await tester.pumpAndSettle();

    for (final screen in telemetry.screens) {
      expect(Routes.all, contains(screen), reason: '$screen is not a declared address');
    }
  });

  testWidgets('the source property tells a visitor from someone signed in', (tester) async {
    var signedIn = false;
    observer.dispose();
    observer = TelemetryRouteObserver(
      router: router,
      telemetry: telemetry,
      isSignedIn: () => signedIn,
    );
    await pumpRouter(tester);
    router.go('/c/modelo-7k2m/2026-2027');
    await tester.pumpAndSettle();

    expect(telemetry.screenProps.last[EventProps.source], EventSources.public);

    signedIn = true;
    router.go('/clube/participacoes');
    await tester.pumpAndSettle();

    expect(telemetry.screenProps.last[EventProps.source], EventSources.signedIn);
  });

  testWidgets('the hook carries the current screen for beforeSend', (tester) async {
    await pumpRouter(tester);

    router.go('/clube/participacoes');
    await tester.pumpAndSettle();

    expect(hooks.currentScreen, Routes.activities);
  });
}
