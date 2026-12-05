import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/ranking_you_card.dart';
import 'package:tekton_core/tekton_core.dart' show Reveal, Skeleton, ValueSwitcher;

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

ValueSwitcher _switcher(WidgetTester tester) =>
    tester.widget<ValueSwitcher>(find.descendant(of: _card, matching: find.byType(ValueSwitcher)));

/// Hosts the card and lets the test refresh the ranking by changing the position.
Future<ValueNotifier<RankingNeighborhood>> _pumpCard(
  WidgetTester tester, {
  required int position,
  bool reduceMotion = false,
}) async {
  final neighborhood = ValueNotifier(RankingNeighborhood(position: position));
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
    container: ProviderContainer(),
  );
  return neighborhood;
}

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

  group('RankingYouCardSkeleton', () {
    // REQ-076: ranking loading: 1 skeleton of the You card, 0 position numbers
    testWidgets('should show a skeleton with no position number', (tester) async {
      await pumpApp(
        tester,
        const Scaffold(body: RankingYouCardSkeleton()),
        container: ProviderContainer(),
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
