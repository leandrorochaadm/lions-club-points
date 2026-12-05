import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';

/// The celebration band on the screen ("+10 pontos").
Finder get celebrationBand => find.byKey(GamificationKeys.approvalCelebration);

/// The confetti particles, drawn only while the burst plays.
Finder get celebrationParticles => find.byKey(CelebrationBurstKeys.particles);

/// The celebration as the member reads it, however the band splits it in texts.
String celebrationPhrase(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: celebrationBand, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number of points inside the celebration phrase.
int celebrationNumber(WidgetTester tester) =>
    int.parse(RegExp(r'\d+').firstMatch(celebrationPhrase(tester))!.group(0)!);

/// Counts every vibration asked to the device (`HapticFeedback`), whatever its kind.
int Function() recordVibrations(WidgetTester tester) {
  var vibrations = 0;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') vibrations++;
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return () => vibrations;
}

/// Pumps frames of [step] until the celebration shows [points] or [limit] passes; returns every number seen on the
/// way, one per frame, and the time it took to reach [points].
Future<({List<int> seen, Duration elapsed})> countUntil(
  WidgetTester tester,
  int points, {
  Duration step = const Duration(milliseconds: 10),
  Duration limit = const Duration(seconds: 3),
}) async {
  final seen = <int>[celebrationNumber(tester)];
  var elapsed = Duration.zero;
  while (seen.last != points && elapsed < limit) {
    await tester.pump(step);
    elapsed += step;
    seen.add(celebrationNumber(tester));
  }
  return (seen: seen, elapsed: elapsed);
}
