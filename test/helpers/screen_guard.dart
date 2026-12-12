import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

const _maxScrollRounds = 10;
const _ambientPump = Duration(seconds: 2);

/// Screen guard: runs the three device settings every page must survive.
///
/// 1. Dark mode with 200% text: the screen builds and scrolls to the end without errors.
/// 2. iOS with 200% text: the same, with the iOS platform behavior.
/// 3. Reduce motion: once the data arrives, no frame is scheduled, so nothing animates.
///
/// [build] and [container] are factories because each case mounts the screen from scratch, and `pumpApp` disposes
/// the container when the test ends.
///
/// Pass [hasAmbientLoop] as `true` for screens with an endless animation (`LivePulse`,
/// `MeshGradient(animate: true)`), which would keep `pumpAndSettle` from ever finishing. The loop must still stop with
/// reduce motion on.
///
/// The page fakes must answer without a real `Future.delayed`, otherwise case 3 sees the frame of the data arriving.
Future<void> expectScreenGuards(
  WidgetTester tester, {
  required Widget Function() build,
  required ProviderContainer Function() container,
  bool hasAmbientLoop = false,
}) async {
  await _unmount(tester);
  await pumpApp(tester, build(), container: container(), brightness: Brightness.dark, textScale: 2);
  await _expectNoErrors(tester, hasAmbientLoop, 'dark + 200% text');

  await _unmount(tester);
  await pumpApp(tester, build(), container: container(), platform: TargetPlatform.iOS, textScale: 2);
  await _expectNoErrors(tester, hasAmbientLoop, 'iOS + 200% text');

  await _unmount(tester);
  await pumpApp(tester, build(), container: container(), reduceMotion: true);
  // Delivers the data of the fakes and draws it.
  await tester.pump();
  await tester.pump();
  expect(tester.binding.hasScheduledFrame, isFalse, reason: 'reduce motion: nothing may animate');
  expect(tester.takeException(), isNull, reason: 'reduce motion');
}

// Without this, the app and the provider scope would be reused with the state of the previous case.
Future<void> _unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox.shrink());

Future<void> _expectNoErrors(WidgetTester tester, bool hasAmbientLoop, String caseName) async {
  await _settle(tester, hasAmbientLoop);
  await _scrollToEnd(tester, hasAmbientLoop);
  expect(tester.takeException(), isNull, reason: caseName);
}

Future<void> _settle(WidgetTester tester, bool hasAmbientLoop) async {
  if (hasAmbientLoop) {
    // A first frame for what a jump just built, so the timers of its entrance run within the fixed time.
    await tester.pump();
    await tester.pump(_ambientPump);
  } else {
    await tester.pumpAndSettle();
  }
}

// Scrolls every vertical scrollable to the bottom, again while a lazy list keeps growing.
Future<void> _scrollToEnd(WidgetTester tester, bool hasAmbientLoop) async {
  final scrollables = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axis == Axis.vertical);
  for (var index = 0; index < scrollables.evaluate().length; index++) {
    var reached = 0.0;
    for (var round = 0; round < _maxScrollRounds; round++) {
      if (index >= scrollables.evaluate().length) break;
      final position = tester.stateList<ScrollableState>(scrollables).elementAt(index).position;
      if (round > 0 && position.maxScrollExtent <= reached) break;
      reached = position.maxScrollExtent;
      position.jumpTo(reached);
      await _settle(tester, hasAmbientLoop);
    }
  }
}
