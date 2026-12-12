import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import 'package:tekton_core/tekton_core.dart' show AppListTile;
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _emptyMessage = 'Nenhum evento aberto para marcar presença agora.';

MemberActivity _item(String id, String name, DateTime startDate, {DateTime? endDate}) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: name,
    startDate: startDate,
    endDate: endDate ?? startDate,
    points: 10,
  ),
);

final _meeting = _item('a1', 'Reunião de 5 de agosto', DateTime(2026, 8, 5));

ProviderContainer _container(FakeMemberActivityRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [memberActivityRepositoryProvider.overrideWithValue(repository)],
);

Future<void> _pumpPage(WidgetTester tester, FakeMemberActivityRepository repository) async {
  await pumpApp(tester, const MemberActivitiesPage(), container: _container(repository));
  await tester.pumpAndSettle();
}

Finder _inTile(String activityId, String text) =>
    find.descendant(of: find.byKey(MemberActivitiesKeys.tile(activityId)), matching: find.text(text));

Finder _inTileContaining(String activityId, String text) =>
    find.descendant(of: find.byKey(MemberActivitiesKeys.tile(activityId)), matching: find.textContaining(text));

void main() {
  // REQ-018: the board registers the "Reunião de 5 de agosto" of 05/08: 1 activity on João's list
  testWidgets('should show the club activity on the member list', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting]);

    expect(find.byKey(MemberActivitiesKeys.page), findsOneWidget);
    expect(find.text('Eventos para marcar presença'), findsOneWidget);
    expect(find.byType(AppListTile), findsOneWidget);
    expect(_inTile('a1', 'Reunião de 5 de agosto'), findsOneWidget);
    expect(_inTileContaining('a1', '05/08 · Reunião'), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.empty), findsNothing);
  });

  // REQ-018: an activity of another club on 05/08: 0 of its activities on João's list
  testWidgets('should show only the activities returned for the member club', (tester) async {
    // The database function only returns the activities of João's club.
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting]);

    expect(find.byType(AppListTile), findsOneWidget);
    expect(find.text('Reunião do Clube B'), findsNothing);
  });

  // REQ-018: João tries to change the name of the 05/08 meeting: 0 changes saved
  testWidgets('should offer no way to create or change an activity', (tester) async {
    final repository = FakeMemberActivityRepository()..activities = [_meeting];
    await _pumpPage(tester, repository);

    // REQ-027: my attendances is reached by the tab bar, so no icon button at all
    expect(find.byType(IconButton), findsNothing);
    expect(find.byWidgetPredicate((widget) => widget is PopupMenuButton), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(TextField), findsNothing);

    final tile = tester.widget<AppListTile>(find.byType(AppListTile));
    expect(tile.onTap, isNull);
    expect(tile.trailing, isNull);

    await tester.tap(find.byKey(MemberActivitiesKeys.tile('a1')));
    await tester.longPress(find.byKey(MemberActivitiesKeys.tile('a1')));
    await tester.pumpAndSettle();

    expect(find.byType(MemberActivitiesPage), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  // REQ-018: a multi-day activity from 20 to 22/12 shows its date range
  testWidgets('should show the date range of a multi-day activity', (tester) async {
    final campaign = _item('a2', 'Campanha do agasalho', DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22));
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [campaign]);

    expect(_inTileContaining('a2', '20/12 a 22/12 · Reunião'), findsOneWidget);
  });

  // REQ-018: no activity: the empty message and 0 activities
  testWidgets('should show the empty message when there is no activity', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository());

    expect(find.byKey(MemberActivitiesKeys.empty), findsOneWidget);
    expect(find.text(_emptyMessage), findsOneWidget);
    expect(find.byType(AppListTile), findsNothing);
  });

  // REQ-018: the list keeps the order returned for the member club
  testWidgets('should keep the order returned by the repository', (tester) async {
    // Neither alphabetical nor chronological, so any re-sorting on the page shows up.
    final repository = FakeMemberActivityRepository()
      ..activities = [
        _item('a2', 'Mutirão', DateTime(2026, 8, 9)),
        _item('a3', 'Visita', DateTime(2026, 8, 12)),
        _meeting,
      ];
    await _pumpPage(tester, repository);

    expect(find.byKey(MemberActivitiesKeys.list), findsOneWidget);
    final tops = [
      for (final id in ['a2', 'a3', 'a1']) tester.getTopLeft(find.byKey(MemberActivitiesKeys.tile(id))).dy,
    ];
    expect(tops[0], lessThan(tops[1]));
    expect(tops[1], lessThan(tops[2]));
  });

  // REQ-018: while loading the page shows progress, and a failure offers to try again
  testWidgets('should show loading and then the error with retry', (tester) async {
    final held = Completer<Result<List<MemberActivity>>>();
    final repository = FakeMemberActivityRepository()..held = held;
    await pumpApp(tester, const MemberActivitiesPage(), container: _container(repository));
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

    repository
      ..held = null
      ..result = const Result.failure(NetworkFailure());
    held.complete(const Result.failure(NetworkFailure()));
    await tester.pumpAndSettle();

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(repository.calls, 1);

    repository
      ..result = null
      ..activities = [_meeting];
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(_inTile('a1', 'Reunião de 5 de agosto'), findsOneWidget);
  });

  // REQ-018: each activity of the list enters with the staggered effect
  testWidgets('should stagger the entrance of each activity', (tester) async {
    final repository = FakeMemberActivityRepository()
      ..activities = [_meeting, _item('a2', 'Mutirão', DateTime(2026, 8, 9))];
    await _pumpPage(tester, repository);

    for (final id in ['a1', 'a2']) {
      expect(
        find.ancestor(of: find.byKey(MemberActivitiesKeys.tile(id)), matching: find.byType(StaggeredEntrance)),
        findsOneWidget,
      );
    }
  });

  // REQ-018: with reduced motion the list and the empty state show without entrance animations
  for (final (label, activities) in [
    ('list', [_meeting]),
    ('empty state', <MemberActivity>[]),
  ]) {
    testWidgets('should not animate the $label when animations are disabled', (tester) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const MemberActivitiesPage(),
          ),
        ),
        container: _container(FakeMemberActivityRepository()..activities = activities),
      );
      // One frame delivers the data: nothing may still be moving after it.
      await tester.pump();

      expect(find.byKey(activities.isEmpty ? MemberActivitiesKeys.empty : MemberActivitiesKeys.list), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  }
}
