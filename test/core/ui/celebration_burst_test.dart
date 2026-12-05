import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/celebration_burst.dart';
import 'package:lions_club_points/core/ui/keys.dart';

import '../../helpers/pump_app.dart';

/// The particles of the burst, drawn only while it plays.
Finder get _particles => find.byKey(CelebrationBurstKeys.particles);

/// Hosts a burst over a screen; [rebuild] rebuilds the parent without removing the burst.
Future<ValueNotifier<int>> _pumpBurst(
  WidgetTester tester, {
  bool play = true,
  bool reduceMotion = false,
  VoidCallback? onDone,
}) async {
  final rebuild = ValueNotifier(0);
  addTearDown(rebuild.dispose);

  await pumpApp(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: rebuild,
            builder: (context, value, _) => Stack(
              children: [
                Center(child: Text('tela $value')),
                Positioned.fill(
                  child: CelebrationBurst(play: play, onDone: onDone),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    container: ProviderContainer(),
  );
  return rebuild;
}

void main() {
  group('CelebrationBurst', () {
    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with confetti
    testWidgets('should draw the confetti once when it is inserted', (tester) async {
      var done = 0;
      await _pumpBurst(tester, onDone: () => done++);
      await tester.pump(const Duration(milliseconds: 16));

      expect(_particles, findsOneWidget);
      expect(done, 0);

      await tester.pumpAndSettle();

      expect(_particles, findsNothing);
      expect(done, 1);
    });

    // REQ-080: the confetti never gets in the way: no touch and nothing read by the screen reader
    testWidgets('should not take touches nor be read by the screen reader', (tester) async {
      await _pumpBurst(tester);
      await tester.pump(const Duration(milliseconds: 16));

      expect(
        find.ancestor(of: _particles, matching: find.byWidgetPredicate((w) => w is IgnorePointer && w.ignoring)),
        findsWidgets,
      );
      expect(
        find.ancestor(of: _particles, matching: find.byWidgetPredicate((w) => w is ExcludeSemantics && w.excluding)),
        findsWidgets,
      );

      await tester.pumpAndSettle();
    });

    // REQ-080: the confetti plays once: rebuilding the screen does not play it again
    testWidgets('should not play again when the screen rebuilds', (tester) async {
      var done = 0;
      final rebuild = await _pumpBurst(tester, onDone: () => done++);
      await tester.pumpAndSettle();

      rebuild.value++;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_particles, findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpAndSettle();
      expect(done, 1);
    });

    // REQ-080: "reduce motion" on, attendance of 10 points approved: 0 confetti
    testWidgets('should draw nothing with reduce motion on', (tester) async {
      await _pumpBurst(tester, reduceMotion: true);

      for (var i = 0; i < 10; i++) {
        expect(_particles, findsNothing);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(_particles, findsNothing);
    });

    // REQ-080: the burst only plays when asked to
    testWidgets('should draw nothing when it is not set to play', (tester) async {
      await _pumpBurst(tester, play: false);
      await tester.pump(const Duration(milliseconds: 16));

      expect(_particles, findsNothing);
      await tester.pumpAndSettle();
    });
  });
}
