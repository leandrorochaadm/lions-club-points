import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:tekton_core/tekton_core.dart' show AppLivingIllustration, AppLoadingList, AppTone;

import '../../helpers/pump_app.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget view, {double textScale = 1, bool reduceMotion = false}) => pumpApp(
    tester,
    Scaffold(body: view),
    container: ProviderContainer(),
    textScale: textScale,
    reduceMotion: reduceMotion,
  );

  EmptyView emptyView({String? actionLabel = 'Add', VoidCallback? onAction}) => EmptyView(
    icon: Icons.inbox,
    title: 'Nothing here',
    hint: 'Add the first one',
    actionLabel: actionLabel,
    onAction: onAction,
  );

  testWidgets('empty state shows the illustration, the texts and the action', (tester) async {
    var taps = 0;
    await pump(tester, emptyView(onAction: () => taps++));
    await tester.pumpAndSettle();

    expect(find.byType(AppLivingIllustration), findsOneWidget);
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Add the first one'), findsOneWidget);
    await tester.tap(find.byKey(StateViewsKeys.emptyAction));
    expect(taps, 1);
  });

  testWidgets('empty state without an action shows no button', (tester) async {
    await pump(tester, emptyView());
    expect(find.byKey(StateViewsKeys.emptyAction), findsNothing);

    await pump(tester, emptyView(actionLabel: null, onAction: () {}));
    expect(find.byKey(StateViewsKeys.emptyAction), findsNothing);
  });

  testWidgets('error state shows the failure and retries', (tester) async {
    var retries = 0;
    await pump(tester, ErrorView(failure: const NetworkFailure(), onRetry: () => retries++));
    await tester.pumpAndSettle();

    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(tester.widget<AppLivingIllustration>(find.byType(AppLivingIllustration)).tone, AppTone.danger);
    expect(
      find.descendant(of: find.byKey(StateViewsKeys.retry), matching: find.text(S.tryAgain)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(StateViewsKeys.retry));
    expect(retries, 1);
  });

  testWidgets('error state without onRetry shows no button', (tester) async {
    await pump(tester, const ErrorView(failure: NetworkFailure()));

    expect(find.byKey(StateViewsKeys.retry), findsNothing);
    expect(find.text(S.tryAgain), findsNothing);
  });

  testWidgets('skeleton does not overflow with a large font', (tester) async {
    await pump(tester, const ListSkeleton(rows: 10), textScale: 2);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(StateViewsKeys.listSkeleton), findsOneWidget);
    expect(find.byType(AppLoadingList), findsOneWidget);
  });

  testWidgets('shrink wrapped skeleton fits inside a column', (tester) async {
    await pump(tester, const Column(children: [ListSkeleton(rows: 3, shrinkWrap: true)]), textScale: 2);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(StateViewsKeys.listSkeleton), findsOneWidget);
    expect(find.byType(AppLoadingList), findsOneWidget);
  });

  testWidgets('empty and error states are still with reduced motion', (tester) async {
    await pump(tester, emptyView(onAction: () {}), reduceMotion: true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await pump(tester, ErrorView(failure: const NetworkFailure(), onRetry: () {}), reduceMotion: true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
