import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/approval_celebration.dart';
import 'package:tekton_core/tekton_core.dart' show CelebratePop, CelebrationBurst, Reveal;

import '../../../../helpers/approval_celebration_helpers.dart';
import '../../../../helpers/pump_app.dart';

/// Hosts the celebration of [points] over a screen.
Future<void> _pumpCelebration(
  WidgetTester tester, {
  int points = 10,
  bool reduceMotion = false,
  VoidCallback? onDismissed,
}) => pumpApp(
  tester,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Scaffold(
        body: Stack(
          children: [
            const Center(child: Text('tela')),
            ApprovalCelebration(points: points, onDismissed: onDismissed),
          ],
        ),
      ),
    ),
  ),
  container: ProviderContainer(),
);

/// Lets the celebration leave on its own, so no timer is left behind.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(ApprovalCelebration.visibleFor);
  await tester.pumpAndSettle();
}

void main() {
  group('ApprovalCelebration', () {
    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos"
    test('should write the celebration as "+10 pontos"', () {
      expect(S.approvalCelebration(10), '+10 pontos');
      expect(S.approvalCelebration(15), '+15 pontos');
    });

    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos" and confetti
    testWidgets('should show "+10 pontos" with the confetti behind it', (tester) async {
      await _pumpCelebration(tester);
      await tester.pump(const Duration(milliseconds: 16));

      expect(celebrationBand, findsOneWidget);
      expect(find.descendant(of: celebrationBand, matching: find.byType(CelebrationBurst)), findsOneWidget);
      expect(celebrationParticles, findsOneWidget);

      await countUntil(tester, 10);
      expect(celebrationPhrase(tester), '+10 pontos');

      await _finish(tester);
    });

    // REQ-080: "+10 pontos": 1 count from 0 to 10, 1 vibration at the end of the count
    testWidgets('should count from 0 to 10 and vibrate once at the end of the count', (tester) async {
      final vibrations = recordVibrations(tester);
      await _pumpCelebration(tester);

      final seen = <int>[celebrationNumber(tester)];
      final vibrationsBeforeTheEnd = <int>[];
      var elapsed = Duration.zero;
      while (seen.last != 10 && elapsed < const Duration(seconds: 3)) {
        vibrationsBeforeTheEnd.add(vibrations());
        await tester.pump(const Duration(milliseconds: 16));
        elapsed += const Duration(milliseconds: 16);
        seen.add(celebrationNumber(tester));
      }

      // One count: it walks up from 0 to 10, passing through the numbers in between.
      expect(seen.first, 0);
      expect(seen.last, 10);
      expect(seen.any((n) => n > 0 && n < 10), isTrue);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
      }
      // No vibration while the points are still counting.
      expect(vibrationsBeforeTheEnd.every((count) => count == 0), isTrue);

      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(vibrations(), 1);

      await _finish(tester);
      expect(vibrations(), 1);
    });

    // REQ-080: "+10 pontos": 1 count, the phrase pops once at the end
    testWidgets('should pop the phrase when the count ends', (tester) async {
      await _pumpCelebration(tester);
      // `CelebratePop` rotates and scales: the scale is the length of the first column of the combined matrices.
      double popScale() => tester
          .widgetList<Transform>(find.descendant(of: find.byType(CelebratePop), matching: find.byType(Transform)))
          .fold(1, (scale, t) => scale * t.transform.getColumn(0).xyz.length);

      var elapsed = Duration.zero;
      while (celebrationNumber(tester) != 10 && elapsed < const Duration(seconds: 3)) {
        expect(popScale(), closeTo(1, 0.001));
        await tester.pump(const Duration(milliseconds: 16));
        elapsed += const Duration(milliseconds: 16);
      }
      expect(celebrationNumber(tester), 10);

      var peak = popScale();
      for (var i = 0; i < 38; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (popScale() > peak) peak = popScale();
      }
      expect(peak, greaterThan(1.05));

      await tester.pump(const Duration(seconds: 1));
      expect(popScale(), closeTo(1, 0.001));

      await _finish(tester);
    });

    // REQ-080: "reduce motion" on, "+10 pontos": "+10 pontos" at once, 0 counts, 0 confetti
    testWidgets('should show the final value at once without confetti with reduce motion on', (tester) async {
      await _pumpCelebration(tester, reduceMotion: true);
      await tester.pump();

      expect(celebrationPhrase(tester), '+10 pontos');
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(celebrationNumber(tester), 10);
        expect(celebrationParticles, findsNothing);
      }

      await _finish(tester);
    });

    // REQ-080: "reduce motion" on, attendance of 10 points approved: "+10 pontos" with short count, 0 confetti,
    // 1 vibration
    testWidgets('should not move on the screen and still vibrate once with reduce motion on', (tester) async {
      final vibrations = recordVibrations(tester);
      await _pumpCelebration(tester, reduceMotion: true);
      await tester.pump();

      final start = tester.getTopLeft(celebrationBand);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getTopLeft(celebrationBand), start);
        expect(celebrationParticles, findsNothing);
      }

      expect(find.descendant(of: celebrationBand, matching: find.byType(Reveal)), findsNothing);
      expect(find.descendant(of: celebrationBand, matching: find.byType(SlideTransition)), findsNothing);
      expect(celebrationPhrase(tester), '+10 pontos');
      expect(vibrations(), 1);

      await _finish(tester);
      expect(vibrations(), 1);
    });

    // REQ-080: the celebration happens once and leaves on its own after a while
    testWidgets('should leave on its own after a while', (tester) async {
      var dismissed = 0;
      await _pumpCelebration(tester, onDismissed: () => dismissed++);
      await countUntil(tester, 10);

      expect(dismissed, 0);

      await _finish(tester);

      expect(dismissed, 1);
      expect(celebrationBand, findsNothing);
    });

    // REQ-080: the member can close the celebration with a touch, and it does not come back
    testWidgets('should leave when touched', (tester) async {
      var dismissed = 0;
      await _pumpCelebration(tester, onDismissed: () => dismissed++);
      await countUntil(tester, 10);

      await tester.tap(celebrationBand);
      await tester.pumpAndSettle();

      expect(dismissed, 1);
      expect(celebrationBand, findsNothing);

      await _finish(tester);
      expect(dismissed, 1);
    });
  });
}
