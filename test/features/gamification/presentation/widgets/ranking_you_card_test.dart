import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/ranking_you_card.dart';
import 'package:tekton_core/tekton_core.dart' show AnimatedCount, Reveal, Skeleton, ValueSwitcher;

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/meeting_streak_fakes.dart';
import '../../../../helpers/pump_app.dart';

Finder get _card => find.byKey(GamificationKeys.youCard);

/// The position texts inside the You card ("3º lugar"), old and new while they swap.
Finder _positionText(String text) => find.descendant(of: _card, matching: find.text(text));

/// The entrance of the You card, wherever it sits around the position.
Finder get _reveal =>
    find.ancestor(of: find.byKey(GamificationKeys.youCardPosition).first, matching: find.byType(Reveal));

double _revealOpacity(WidgetTester tester) => tester
    .widget<FadeTransition>(find.descendant(of: _reveal, matching: find.byType(FadeTransition)).first)
    .opacity
    .value;

/// The slide of the position; the main phrase has its own (REQ-079).
ValueSwitcher _switcher(WidgetTester tester) =>
    tester.widget<ValueSwitcher>(find.byKey(GamificationKeys.youCardPosition));

Finder get _climb => find.byKey(GamificationKeys.youCardClimb);

/// The climb phrase as the member reads it, however the card splits it in texts.
String _climbPhrase(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: _climb, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number of points inside the climb phrase.
int _climbNumber(WidgetTester tester) => int.parse(RegExp(r'\d+').firstMatch(_climbPhrase(tester))!.group(0)!);

/// The main phrase of the card (climb, tie, lead or ahead by participations), swapped by its own slide.
Finder get _standing => find.byKey(GamificationKeys.youCardStanding);

/// A main phrase inside the card, old and new while they swap.
Finder _standingText(String text) => find.descendant(of: _standing, matching: find.text(text));

/// The main phrase as the member reads it, however the card splits it in texts.
String _standingPhrase(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: _standing, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number of points inside the lead phrase.
int _leadNumber(WidgetTester tester) => int.parse(RegExp(r'\d+').firstMatch(_standingPhrase(tester))!.group(0)!);

const _tiedPhrase = 'Você está empatado. 1 ponto e você passa.';
const _aheadPhrase = 'Você está na frente pelo número de eventos';

Finder get _passWarning => find.byKey(GamificationKeys.youCardPassWarning);

/// The pass warning as the member reads it, however the card splits it in texts.
String _passWarningPhrase(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: _passWarning, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number of points inside the pass warning.
int _passWarningNumber(WidgetTester tester) =>
    int.parse(RegExp(r'\d+').firstMatch(_passWarningPhrase(tester))!.group(0)!);

/// Hosts the card and lets the test refresh the ranking by changing the position.
Future<ValueNotifier<RankingNeighborhood>> _pumpCard(
  WidgetTester tester, {
  required int position,
  int? pointsToClimb,
  int? pointsToBePassed,
  RankingStanding standing = RankingStanding.climb,
  int? leadPoints,
  bool reduceMotion = false,
  ProviderContainer? container,
}) async {
  final neighborhood = ValueNotifier(
    RankingNeighborhood(
      position: position,
      pointsToClimb: pointsToClimb,
      pointsToBePassed: pointsToBePassed,
      standing: standing,
      leadPoints: leadPoints,
    ),
  );
  addTearDown(neighborhood.dispose);

  await pumpApp(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(
          body: ValueListenableBuilder<RankingNeighborhood>(
            valueListenable: neighborhood,
            builder: (context, value, _) => RankingYouCard(neighborhood: value),
          ),
        ),
      ),
    ),
    container: container ?? _streakContainer(FakeMeetingStreakRepository()),
  );
  return neighborhood;
}

/// Day of the club clock used by the streak tests: after the meetings of 08/05, 08/12 and 08/19.
final _today = DateTime(2026, 8, 20);

/// Container with the meeting streak read from [repository]; no test of the card touches Supabase.
ProviderContainer _streakContainer(FakeMeetingStreakRepository repository, {DateTime? today}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    meetingStreakRepositoryProvider.overrideWithValue(repository),
    memberTodayProvider.overrideWith((ref) async => today ?? _today),
  ],
);

/// The meeting streak line of the card.
Finder get _streak => find.byKey(GamificationKeys.youCardStreak);

/// The streak phrase as the member reads it, however the card splits it in texts; empty when there is no line.
String _streakPhrase(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(of: _streak, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number inside the streak phrase.
int _streakNumber(WidgetTester tester) => int.parse(RegExp(r'\d+').firstMatch(_streakPhrase(tester))!.group(0)!);

/// Hosts the card in 3rd place with the meeting streak of [repository]; returns the container to refresh the streak.
Future<ProviderContainer> _pumpStreakCard(
  WidgetTester tester,
  FakeMeetingStreakRepository repository, {
  DateTime? today,
  bool reduceMotion = false,
}) async {
  final container = _streakContainer(repository, today: today);
  await _pumpCard(tester, position: 3, reduceMotion: reduceMotion, container: container);
  return container;
}

/// 08/05 and 08/12 approved: "2 reuniões seguidas".
List<MemberActivity> get _twoInARow => [
  streakMeeting('12-08', DateTime(2026, 8, 12), status: AttendanceStatus.approved),
  streakMeeting('05-08', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
];

void main() {
  group('RankingYouCard', () {
    // REQ-076: João signed in, 3rd in the current year's ranking: 1 You card with "3rd place"
    testWidgets('should show the position as "3º lugar"', (tester) async {
      await _pumpCard(tester, position: 3);
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(GamificationKeys.youCardPosition),
          matching: find.text('3º lugar'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
    });

    // REQ-076: João opens the ranking in 3rd place: 1 entrance of the You card
    testWidgets('should enter once when it appears', (tester) async {
      await _pumpCard(tester, position: 3);
      await tester.pump();

      expect(_reveal, findsOneWidget);
      expect(_revealOpacity(tester), lessThan(1));

      await tester.pumpAndSettle();
      expect(_revealOpacity(tester), 1);
    });

    // REQ-076: the You card enters only once: refreshing the ranking does not make it enter again
    testWidgets('should not enter again when the ranking refreshes', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_reveal, findsOneWidget);
      expect(_revealOpacity(tester), 1);
    });

    // REQ-076: João in 3rd refreshes the ranking and goes to 2nd: "2º lugar" comes in rising, 1 swap
    testWidgets('should slide "2º lugar" in rising when João goes from 3rd to 2nd', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_switcher(tester).direction, AxisDirection.up);
      // Mid-swap the old and the new position overlap: 1 swap.
      expect(_positionText('3º lugar'), findsOneWidget);
      expect(_positionText('2º lugar'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_positionText('3º lugar'), findsNothing);
      expect(_positionText('2º lugar'), findsOneWidget);
    });

    // REQ-076: João in 2nd refreshes the ranking and falls to 4th: "4º lugar" comes in falling, 1 swap
    testWidgets('should slide "4º lugar" in falling when João goes from 2nd to 4th', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 2);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_switcher(tester).direction, AxisDirection.down);
      expect(_positionText('2º lugar'), findsOneWidget);
      expect(_positionText('4º lugar'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_positionText('2º lugar'), findsNothing);
      expect(_positionText('4º lugar'), findsOneWidget);
    });

    // REQ-076: João in 3rd refreshes the ranking and stays 3rd: 0 swaps
    testWidgets('should not swap when the position stays the same', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 3);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(_positionText('3º lugar'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    // REQ-076: "reduce motion" on, João goes from 3rd to 2nd: "2º lugar" in place, 0 slides
    testWidgets('should show "2º lugar" in place with reduce motion on', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, reduceMotion: true);
      await tester.pump();

      // No entrance either: the card is already fully there on the first frame.
      expect(_revealOpacity(tester), 1);

      neighborhood.value = const RankingNeighborhood(position: 2);
      await tester.pump();
      await tester.pump();

      expect(_positionText('3º lugar'), findsNothing);
      expect(_positionText('2º lugar'), findsOneWidget);
    });
  });

  group('RankingYouCard climb phrase', () {
    // REQ-077: above with 40 points, João with 32: "Faltam 9 pontos para você subir de posição"
    testWidgets('should show "Faltam 9 pontos para você subir de posição"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9);
      await tester.pumpAndSettle();

      expect(_climb, findsOneWidget);
      expect(_climbPhrase(tester), 'Faltam 9 pontos para você subir de posição');
    });

    // REQ-077: above with 33 points, João with 32: "Faltam 2 pontos para você subir de posição"
    testWidgets('should show "Faltam 2 pontos para você subir de posição"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 2);
      await tester.pumpAndSettle();

      expect(_climbPhrase(tester), 'Faltam 2 pontos para você subir de posição');
    });

    // REQ-077: above with 32 points and more participations, João with 32 (different positions):
    // "Falta 1 ponto para você subir de posição"
    testWidgets('should show the singular "Falta 1 ponto para você subir de posição"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 1);
      await tester.pumpAndSettle();

      expect(_climbPhrase(tester), 'Falta 1 ponto para você subir de posição');
    });

    // REQ-077: João 1st alone: 0 phrases of climbing a position
    testWidgets('should show no climb phrase when there is nothing to climb', (tester) async {
      await _pumpCard(tester, position: 1);
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_climb, findsNothing);
      expect(find.textContaining('subir de posição'), findsNothing);
    });

    // REQ-077: "Faltam 9 pontos para você subir de posição", refreshes and 4 are left: 1 count from 9 to 4
    testWidgets('should count from 9 down to 4 when the gap shrinks', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, pointsToClimb: 9);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 3, pointsToClimb: 4);
      await tester.pump();

      final seen = <int>[_climbNumber(tester)];
      expect(tester.hasRunningAnimations, isTrue);
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_climbNumber(tester));
      }

      expect(
        tester.widget<AnimatedCount>(find.descendant(of: _climb, matching: find.byType(AnimatedCount))).value,
        4,
      );
      // One count: it walks down from 9 to 4, passing through the numbers in between.
      expect(seen.first, 9);
      expect(seen.last, 4);
      expect(seen.any((n) => n > 4 && n < 9), isTrue);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]));
      }
      // The phrase keeps the plural of the final value.
      expect(_climbPhrase(tester), 'Faltam 4 pontos para você subir de posição');
    });

    // REQ-077: "Faltam 9 pontos para você subir de posição", refreshes and 9 are still left: 0 counts
    testWidgets('should not count when the gap stays the same', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, pointsToClimb: 9);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 3, pointsToClimb: 9);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.hasRunningAnimations, isFalse);
      expect(_climbPhrase(tester), 'Faltam 9 pontos para você subir de posição');
    });

    // REQ-077: when X changes, the phrase takes the singular or plural of the final value
    testWidgets('should end in the singular when the gap counts down to 1', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, pointsToClimb: 4);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 3, pointsToClimb: 1);
      await tester.pumpAndSettle();

      expect(_climbPhrase(tester), 'Falta 1 ponto para você subir de posição');
    });

    // REQ-077: "reduce motion" on, from 9 to 4: "Faltam 4 pontos para você subir de posição" at once, 0 counts
    testWidgets('should show "Faltam 4 pontos" at once with reduce motion on', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, pointsToClimb: 9, reduceMotion: true);
      await tester.pump();

      neighborhood.value = const RankingNeighborhood(position: 3, pointsToClimb: 4);
      await tester.pump();
      await tester.pump();

      expect(_climbPhrase(tester), 'Faltam 4 pontos para você subir de posição');
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('RankingYouCard pass warning', () {
    // REQ-078: João with 32 points, below with 25: "Faltam 8 pontos para alguém te passar"
    testWidgets('should show "Faltam 8 pontos para alguém te passar"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9, pointsToBePassed: 8);
      await tester.pumpAndSettle();

      expect(_passWarning, findsOneWidget);
      expect(_passWarningPhrase(tester), 'Faltam 8 pontos para alguém te passar');
    });

    // REQ-078: João with 32 points, below with 31: "Faltam 2 pontos para alguém te passar"
    testWidgets('should show "Faltam 2 pontos para alguém te passar"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9, pointsToBePassed: 2);
      await tester.pumpAndSettle();

      expect(_passWarningPhrase(tester), 'Faltam 2 pontos para alguém te passar');
    });

    // REQ-078: João with 32 points and more participations, below with 32 (different positions):
    // "Falta 1 ponto para alguém te passar"
    testWidgets('should show the singular "Falta 1 ponto para alguém te passar"', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9, pointsToBePassed: 1);
      await tester.pumpAndSettle();

      expect(_passWarningPhrase(tester), 'Falta 1 ponto para alguém te passar');
    });

    // REQ-078: João in the last position: 0 warnings
    testWidgets('should show no warning when João is in the last position', (tester) async {
      await _pumpCard(tester, position: 4, pointsToClimb: 9);
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_passWarning, findsNothing);
      expect(find.textContaining('alguém te passar'), findsNothing);
    });

    // REQ-078: the warning shows next to the climb phrase, in the same You card
    testWidgets('should show the warning and the climb phrase together', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9, pointsToBePassed: 8);
      await tester.pumpAndSettle();

      expect(find.descendant(of: _card, matching: _passWarning), findsOneWidget);
      expect(_climbPhrase(tester), 'Faltam 9 pontos para você subir de posição');
      expect(_passWarningPhrase(tester), 'Faltam 8 pontos para alguém te passar');
    });

    // REQ-078: "Faltam 8 pontos para alguém te passar", refreshes and 3 are left: 1 count from 8 to 3
    testWidgets('should count from 8 down to 3 when the gap below shrinks', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 2, pointsToBePassed: 8);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2, pointsToBePassed: 3);
      await tester.pump();

      final seen = <int>[_passWarningNumber(tester)];
      expect(tester.hasRunningAnimations, isTrue);
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_passWarningNumber(tester));
      }

      expect(
        tester.widget<AnimatedCount>(find.descendant(of: _passWarning, matching: find.byType(AnimatedCount))).value,
        3,
      );
      // One count: it walks down from 8 to 3, passing through the numbers in between.
      expect(seen.first, 8);
      expect(seen.last, 3);
      expect(seen.any((n) => n > 3 && n < 8), isTrue);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]));
      }
      expect(_passWarningPhrase(tester), 'Faltam 3 pontos para alguém te passar');
    });

    // REQ-078: "Faltam 8 pontos para alguém te passar", refreshes and 8 are still left: 0 counts
    testWidgets('should not count when the gap below stays the same', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 2, pointsToBePassed: 8);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2, pointsToBePassed: 8);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.hasRunningAnimations, isFalse);
      expect(_passWarningPhrase(tester), 'Faltam 8 pontos para alguém te passar');
    });

    // REQ-078: with X equal to 1 the phrase is singular, also after counting down to it
    testWidgets('should end in the singular when the gap below counts down to 1', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 2, pointsToBePassed: 3);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2, pointsToBePassed: 1);
      await tester.pumpAndSettle();

      expect(_passWarningPhrase(tester), 'Falta 1 ponto para alguém te passar');
    });

    // REQ-078: "reduce motion" on, from 8 to 3: "Faltam 3 pontos para alguém te passar" at once, 0 counts
    testWidgets('should show "Faltam 3 pontos para alguém te passar" at once with reduce motion on', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 2, pointsToBePassed: 8, reduceMotion: true);
      await tester.pump();

      neighborhood.value = const RankingNeighborhood(position: 2, pointsToBePassed: 3);
      await tester.pump();
      await tester.pump();

      expect(_passWarningPhrase(tester), 'Faltam 3 pontos para alguém te passar');
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('RankingYouCard lead and tie', () {
    // REQ-079: João 1st with 50 points, 2nd with 42: "Você tem 8 pontos de vantagem", 0 warnings about the one below
    testWidgets('should show only "Você tem 8 pontos de vantagem" when João is 1st alone', (tester) async {
      await _pumpCard(tester, position: 1, standing: RankingStanding.lead, leadPoints: 8);
      await tester.pumpAndSettle();

      expect(find.descendant(of: _card, matching: _standing), findsOneWidget);
      expect(_standingPhrase(tester), 'Você tem 8 pontos de vantagem');
      expect(_passWarning, findsNothing);
      expect(find.textContaining('alguém te passar'), findsNothing);
      expect(_climb, findsNothing);
      expect(find.textContaining('subir de posição'), findsNothing);
    });

    // REQ-079: João 1st with 43 points, 2nd with 42: "Você tem 1 ponto de vantagem"
    testWidgets('should show the singular "Você tem 1 ponto de vantagem"', (tester) async {
      await _pumpCard(tester, position: 1, standing: RankingStanding.lead, leadPoints: 1);
      await tester.pumpAndSettle();

      expect(_standingPhrase(tester), 'Você tem 1 ponto de vantagem');
    });

    // REQ-079: João 1st with 42 points and more participations, 2nd with 42: 0 points of lead,
    // "Você está na frente pelo número de eventos"
    testWidgets('should show "Você está na frente pelo número de eventos" with 0 points of lead', (tester) async {
      await _pumpCard(tester, position: 1, standing: RankingStanding.aheadByParticipations, leadPoints: 0);
      await tester.pumpAndSettle();

      expect(_standingPhrase(tester), _aheadPhrase);
      expect(find.textContaining('vantagem'), findsNothing);
      expect(_passWarning, findsNothing);
    });

    // REQ-079: João and Maria 1st with 42 points, 3rd with 30: "Você está empatado. 1 ponto e você passa." and
    // "Faltam 13 pontos para alguém te passar"
    testWidgets('should show the tie phrase and keep "Faltam 13 pontos para alguém te passar"', (tester) async {
      await _pumpCard(tester, position: 1, standing: RankingStanding.tied, pointsToBePassed: 13);
      await tester.pumpAndSettle();

      expect(_standingPhrase(tester), _tiedPhrase);
      expect(find.descendant(of: _card, matching: _passWarning), findsOneWidget);
      expect(_passWarningPhrase(tester), 'Faltam 13 pontos para alguém te passar');
      expect(find.textContaining('vantagem'), findsNothing);
    });

    // REQ-079: João and Maria 3rd with 20 points, 2nd with 25, nobody below: "Você está empatado. 1 ponto e você
    // passa.", 0 phrases of climbing a position, 0 warnings
    testWidgets('should show the tie phrase with no climb phrase and no warning in the last position', (tester) async {
      await _pumpCard(tester, position: 3, standing: RankingStanding.tied);
      await tester.pumpAndSettle();

      expect(_standingPhrase(tester), _tiedPhrase);
      expect(_climb, findsNothing);
      expect(find.textContaining('subir de posição'), findsNothing);
      expect(_passWarning, findsNothing);
      expect(find.textContaining('alguém te passar'), findsNothing);
    });

    // REQ-079: every member with 0 points: "Você está empatado. 1 ponto e você passa.", 0 warnings
    testWidgets('should show the tie phrase with no warning when every member has 0 points', (tester) async {
      await _pumpCard(tester, position: 1, standing: RankingStanding.tied);
      await tester.pumpAndSettle();

      expect(_standingPhrase(tester), _tiedPhrase);
      expect(_passWarning, findsNothing);
    });

    // REQ-079: below the 1st place and not tied, the main phrase is the climb phrase (REQ-077)
    testWidgets('should show the climb phrase as the main phrase when João is climbing', (tester) async {
      await _pumpCard(tester, position: 2, pointsToClimb: 9);
      await tester.pumpAndSettle();

      expect(find.descendant(of: _standing, matching: _climb), findsOneWidget);
      expect(_standingPhrase(tester), 'Faltam 9 pontos para você subir de posição');
    });

    // REQ-079: "Você tem 8 pontos de vantagem", refreshes and goes to 5: 1 count from 8 to 5
    testWidgets('should count from 8 down to 5 when the lead shrinks', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 1, standing: RankingStanding.lead, leadPoints: 8);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 1, standing: RankingStanding.lead, leadPoints: 5);
      await tester.pump();

      final seen = <int>[_leadNumber(tester)];
      expect(tester.hasRunningAnimations, isTrue);
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_leadNumber(tester));
      }

      expect(
        tester.widget<AnimatedCount>(find.descendant(of: _standing, matching: find.byType(AnimatedCount))).value,
        5,
      );
      // One count: it walks down from 8 to 5, passing through the numbers in between.
      expect(seen.first, 8);
      expect(seen.last, 5);
      expect(seen.any((n) => n > 5 && n < 8), isTrue);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]));
      }
      expect(_standingPhrase(tester), 'Você tem 5 pontos de vantagem');
    });

    // REQ-079: "Faltam 2 pontos para você subir de posição" goes to "Você está empatado. 1 ponto e você passa.":
    // 1 phrase swap
    testWidgets('should slide the tie phrase in when the climb phrase turns into a tie', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 3, pointsToClimb: 2);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(position: 2, standing: RankingStanding.tied);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.widget<ValueSwitcher>(_standing).valueKey, RankingStanding.tied);
      // Mid-swap the old and the new phrase overlap: 1 swap.
      expect(_standingText('Faltam 2 pontos para você subir de posição'), findsOneWidget);
      expect(_standingText(_tiedPhrase), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_standingText('Faltam 2 pontos para você subir de posição'), findsNothing);
      expect(_standingText(_tiedPhrase), findsOneWidget);
    });

    // REQ-079: "Você está empatado. 1 ponto e você passa." stays the same on refresh: 0 phrase swaps
    testWidgets('should not swap when the tie stays on refresh', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 1, standing: RankingStanding.tied, pointsToBePassed: 13);
      await tester.pumpAndSettle();

      neighborhood.value = const RankingNeighborhood(
        position: 1,
        standing: RankingStanding.tied,
        pointsToBePassed: 13,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.hasRunningAnimations, isFalse);
      expect(_standingText(_tiedPhrase), findsOneWidget);
    });

    // REQ-079: "reduce motion" on, the tie turns into "Você tem 1 ponto de vantagem": 1 new phrase at once, 0 slides
    testWidgets('should show "Você tem 1 ponto de vantagem" at once with reduce motion on', (tester) async {
      final neighborhood = await _pumpCard(tester, position: 1, standing: RankingStanding.tied, reduceMotion: true);
      await tester.pump();

      neighborhood.value = const RankingNeighborhood(position: 1, standing: RankingStanding.lead, leadPoints: 1);
      await tester.pump();
      await tester.pump();

      expect(_standingText(_tiedPhrase), findsNothing);
      expect(_standingText('Você tem 1 ponto de vantagem'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('RankingYouCard meeting streak', () {
    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    testWidgets('should show "3 reuniões seguidas" in the You card', (tester) async {
      final repository = FakeMeetingStreakRepository()
        ..activities = [
          streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
          ..._twoInARow,
        ];
      await _pumpStreakCard(tester, repository);
      await tester.pumpAndSettle();

      expect(find.descendant(of: _card, matching: _streak), findsOneWidget);
      expect(_streakPhrase(tester), '3 reuniões seguidas');
      // The line carries an icon too: the number is never the only sign.
      expect(find.descendant(of: _streak, matching: find.byType(Icon)), findsOneWidget);
      expect(repository.calls, 1);
    });

    // REQ-081: 08/05 approved, 08/12 without attendance and the deadline over, 08/19 approved: "1 reunião seguida"
    testWidgets('should show the singular "1 reunião seguida"', (tester) async {
      final repository = FakeMeetingStreakRepository()
        ..activities = [
          streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
          streakMeeting('12-08', DateTime(2026, 8, 12)),
          streakMeeting('05-08', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
        ];
      // On 09/12 the deadline to mark the meeting of 08/12 is over.
      await _pumpStreakCard(tester, repository, today: DateTime(2026, 9, 12));
      await tester.pumpAndSettle();

      expect(_streakPhrase(tester), '1 reunião seguida');
    });

    // REQ-081: 08/05 and 08/12 approved, 08/19 rejected: 0 phrases
    testWidgets('should show no streak phrase with a streak of 0', (tester) async {
      final repository = FakeMeetingStreakRepository()
        ..activities = [
          streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.rejected),
          ..._twoInARow,
        ];
      await _pumpStreakCard(tester, repository);
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_streakPhrase(tester), isEmpty);
      expect(find.textContaining('seguida'), findsNothing);
    });

    // REQ-081: "2 reuniões seguidas" goes to 3: 1 count from 2 to 3, "3 reuniões seguidas"
    testWidgets('should count from 2 up to 3 when the streak grows', (tester) async {
      final repository = FakeMeetingStreakRepository()..activities = _twoInARow;
      final container = await _pumpStreakCard(tester, repository);
      await tester.pumpAndSettle();
      expect(_streakPhrase(tester), '2 reuniões seguidas');

      repository.activities = [
        streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
        ..._twoInARow,
      ];
      container.invalidate(myMeetingStreakProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      final seen = <int>[_streakNumber(tester)];
      expect(tester.hasRunningAnimations, isTrue);
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_streakNumber(tester));
      }

      expect(
        tester.widget<AnimatedCount>(find.descendant(of: _streak, matching: find.byType(AnimatedCount))).value,
        3,
      );
      // One count: it walks up from 2 to 3, never down.
      expect(seen.first, 2);
      expect(seen.last, 3);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
      }
      expect(_streakPhrase(tester), '3 reuniões seguidas');
    });

    // REQ-081: "2 reuniões seguidas" refreshes and stays 2: 0 counts
    testWidgets('should not count when the streak stays the same', (tester) async {
      final repository = FakeMeetingStreakRepository()..activities = _twoInARow;
      final container = await _pumpStreakCard(tester, repository);
      await tester.pumpAndSettle();

      container.invalidate(myMeetingStreakProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(tester.hasRunningAnimations, isFalse);
      expect(_streakPhrase(tester), '2 reuniões seguidas');
    });

    // REQ-081: "2 reuniões seguidas" goes to 0: 0 phrases, 0 celebrations
    testWidgets('should take the phrase out with no celebration nor notice when the streak drops to 0', (
      tester,
    ) async {
      final repository = FakeMeetingStreakRepository()..activities = _twoInARow;
      final container = await _pumpStreakCard(tester, repository, today: DateTime(2026, 8, 27));
      await tester.pumpAndSettle();
      expect(_streakPhrase(tester), '2 reuniões seguidas');
      final textsBefore = find.descendant(of: _card, matching: find.byType(Text)).evaluate().length;

      repository.activities = [
        streakMeeting('26-08', DateTime(2026, 8, 26), status: AttendanceStatus.rejected),
        ..._twoInARow,
      ];
      container.invalidate(myMeetingStreakProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      // While the line shrinks away it never counts down nor shows a 0.
      while (tester.hasRunningAnimations) {
        expect(find.textContaining('0 reuniões'), findsNothing);
        expect(find.textContaining('0 reunião'), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(_streakPhrase(tester), isEmpty);
      expect(find.textContaining('seguida'), findsNothing);
      // No celebration nor notice: no snack bar, no dialog, no new text in the card.
      expect(toastFinder, findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(find.descendant(of: _card, matching: find.byType(Text)).evaluate().length, lessThan(textsBefore));
      expect(_card, findsOneWidget);
    });

    // REQ-081: "reduce motion" on, from 2 to 3: "3 reuniões seguidas" at once, 0 counts
    testWidgets('should show "3 reuniões seguidas" at once with reduce motion on', (tester) async {
      final repository = FakeMeetingStreakRepository()..activities = _twoInARow;
      final container = await _pumpStreakCard(tester, repository, reduceMotion: true);
      await tester.pumpAndSettle();
      expect(_streakPhrase(tester), '2 reuniões seguidas');

      repository.activities = [
        streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
        ..._twoInARow,
      ];
      container.invalidate(myMeetingStreakProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(_streakPhrase(tester), '3 reuniões seguidas');
      expect(tester.hasRunningAnimations, isFalse);
    });

    // REQ-081: the streak still loading: the You card shows with no streak line and no number of meetings
    testWidgets('should show the You card with no streak line while the streak loads', (tester) async {
      final repository = FakeMeetingStreakRepository()..held = Completer<Result<List<MemberActivity>>>();
      await _pumpStreakCard(tester, repository);
      await tester.pump();
      await tester.pump();

      expect(_card, findsOneWidget);
      expect(_streakPhrase(tester), isEmpty);
      expect(find.textContaining('seguida'), findsNothing);
    });

    // REQ-081: the streak cannot be read: the You card shows with no streak line and no message
    testWidgets('should show the You card with no streak line and no message when the streak fails', (tester) async {
      final repository = FakeMeetingStreakRepository()..result = const Result.failure(NetworkFailure());
      await _pumpStreakCard(tester, repository);
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_streakPhrase(tester), isEmpty);
      expect(find.textContaining('seguida'), findsNothing);
      expect(toastFinder, findsNothing);
      expect(find.textContaining('Não foi possível'), findsNothing);
    });
  });

  group('RankingYouCardSkeleton', () {
    // REQ-076: ranking loading: 1 skeleton of the You card, 0 position numbers
    testWidgets('should show a skeleton with no position number', (tester) async {
      await pumpApp(
        tester,
        const Scaffold(body: RankingYouCardSkeleton()),
        container: _streakContainer(FakeMeetingStreakRepository()),
      );
      await tester.pump();

      expect(find.byKey(GamificationKeys.youCardSkeleton), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(GamificationKeys.youCardSkeleton), matching: find.byType(Skeleton)),
        findsOneWidget,
      );
      expect(find.byKey(GamificationKeys.youCardPosition), findsNothing);
      expect(find.textContaining(RegExp(r'\d')), findsNothing);
    });
  });
}
