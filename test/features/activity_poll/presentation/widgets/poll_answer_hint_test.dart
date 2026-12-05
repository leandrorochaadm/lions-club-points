import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:tekton_core/tekton_core.dart' show AppTone, AppToneContext;

import '../../../../helpers/pump_app.dart';

Future<void> _pump(WidgetTester tester, PollChoice choice) async {
  await pumpApp(
    tester,
    Scaffold(
      body: Center(child: PollAnswerHint(choice: choice)),
    ),
    container: ProviderContainer(),
  );
  await tester.pump();
}

Finder get _icon => find.descendant(of: find.byType(PollAnswerHint), matching: find.byType(Icon));

Color? _iconColor(WidgetTester tester) {
  final icon = tester.widget<Icon>(_icon);
  return icon.color ?? IconTheme.of(tester.element(_icon)).color;
}

Color _accentOf(WidgetTester tester, AppTone tone) => tester.element(find.byType(PollAnswerHint)).tone(tone).accent;

void main() {
  group('PollAnswerHint', () {
    // REQ-085: "Disse que ia" with an icon in the success tone
    testWidgets('should show Disse que ia with the success tone', (tester) async {
      await _pump(tester, PollChoice.going);

      expect(find.text(S.saidGoing), findsOneWidget);
      expect(_icon, findsOneWidget);
      expect(_iconColor(tester), _accentOf(tester, AppTone.success));
    });

    // REQ-085: "Disse que não ia" with an icon in the warning tone
    testWidgets('should show Disse que não ia with the warning tone', (tester) async {
      await _pump(tester, PollChoice.notGoing);

      expect(find.text(S.saidNotGoing), findsOneWidget);
      expect(_icon, findsOneWidget);
      expect(_iconColor(tester), _accentOf(tester, AppTone.warning));
    });

    // REQ-085: the hint is still, without any effect
    testWidgets('should not animate', (tester) async {
      await _pump(tester, PollChoice.going);

      expect(tester.hasRunningAnimations, isFalse);
      expect(
        find.descendant(
          of: find.byType(PollAnswerHint),
          matching: find.byWidgetPredicate((widget) => widget is ImplicitlyAnimatedWidget || widget is AnimatedWidget),
        ),
        findsNothing,
      );
    });
  });
}
