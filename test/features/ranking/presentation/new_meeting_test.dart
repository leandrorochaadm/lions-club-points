import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tekton_core/tekton_core.dart' show AppFab;
import 'package:tekton_core/tekton_core.dart' show NudgeHint;
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
);

const _activitiesScreen = 'tela: participações';
const _newActivityScreen = 'tela: novo evento';

class _FakeAuth implements AuthRepository {
  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _clubContainer({YearStatus? status}) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    nowProvider.overrideWithValue(DateTime.utc(2026, 8, 5, 15)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubYearsProvider(_club.id).overrideWith((ref) async => const [_year]),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
        status: status ?? YearStatus.open(_year),
        hasActivity: true,
      ),
    ),
  ],
);

ProviderContainer _containerWithActivity({required bool hasActivity, YearStatus? status}) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    nowProvider.overrideWithValue(DateTime.utc(2026, 8, 5, 15)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubYearsProvider(_club.id).overrideWith((ref) async => const [_year]),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
        status: status ?? YearStatus.open(_year),
        hasActivity: hasActivity,
      ),
    ),
  ],
);

/// Same nesting as the app router: the activity form is a sub-route of the activities list, which is a sub-route
/// of the home screen. Placeholders stand in for the two inner screens.
Future<void> _openHome(WidgetTester tester, ProviderContainer container) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: Routes.club,
    routes: [
      GoRoute(
        path: Routes.club,
        builder: (context, state) => const ClubRankingPage(),
        routes: [
          GoRoute(
            path: Routes.relativeTo(Routes.club, Routes.activities),
            builder: (context, state) => const Scaffold(body: Text(_activitiesScreen)),
            routes: [
              GoRoute(
                path: Routes.relativeTo(Routes.activities, Routes.newActivity),
                builder: (context, state) => const Scaffold(body: Text(_newActivityScreen)),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _button = find.byKey(RankingKeys.newMeetingButton);

// Rule 16: "Nova reunião" is the floating button of the board ranking.
bool _isButtonEnabled(WidgetTester tester) => tester.widget<AppFab>(_button).onPressed != null;

NudgeHint _nudgeOf(WidgetTester tester) =>
    tester.widget<NudgeHint>(find.ancestor(of: _button, matching: find.byType(NudgeHint)));

void main() {
  // REQ-060 C1: "Nova reunião" opens the activity form, where the board picks the type and the dates
  testWidgets('should open the activity form without asking for the type', (tester) async {
    await _openHome(tester, _clubContainer());

    await tester.tap(_button);
    await tester.pumpAndSettle();

    expect(find.text(_newActivityScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  // REQ-060 C3: going back from the form without saving returns to the ranking
  testWidgets('should return to the home screen when going back from the form', (tester) async {
    await _openHome(tester, _clubContainer());

    await tester.tap(_button);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(ClubRankingPage), findsOneWidget);
    expect(find.text(_activitiesScreen), findsNothing);
    expect(_isButtonEnabled(tester), isTrue);
  });

  // REQ-107 C1: open year 2026/27: 1 "Nova reunião" button enabled
  testWidgets('should enable the "Nova reunião" button when the year is open', (tester) async {
    await _openHome(tester, _clubContainer());

    expect(_isButtonEnabled(tester), isTrue);
    expect(find.descendant(of: _button, matching: find.text(S.newMeeting)), findsOneWidget);
  });

  // REQ-107 C2: year closed on 30/06/2027, the board taps the button: 1 "Ano encerrado" button disabled, 0 forms
  testWidgets('should keep the button disabled when the year is closed', (tester) async {
    await _openHome(
      tester,
      _clubContainer(
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      ),
    );

    expect(_isButtonEnabled(tester), isFalse);
    expect(find.descendant(of: _button, matching: find.text(S.yearClosedShort)), findsOneWidget);

    await tester.tap(_button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text(_newActivityScreen), findsNothing);
  });

  // REQ-107 C3: year closed on 30/06/2027 and reopened on 02/07/2027: 1 "Nova reunião" button enabled
  testWidgets('should enable the button again when the year is reopened', (tester) async {
    await _openHome(
      tester,
      _clubContainer(
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30), reopenedAt: DateTime(2027, 7, 2)),
      ),
    );

    expect(_isButtonEnabled(tester), isTrue);
    expect(find.descendant(of: _button, matching: find.text(S.newMeeting)), findsOneWidget);
  });

  testWidgets('should label the button "Nova reunião"', (tester) async {
    await _openHome(tester, _clubContainer());

    expect(find.descendant(of: _button, matching: find.text('Nova reunião')), findsOneWidget);
  });

  testWidgets('should nudge new meeting when the year has no activity', (tester) async {
    await _openHome(tester, _containerWithActivity(hasActivity: false));

    expect(_nudgeOf(tester).active, isTrue);
    expect(_isButtonEnabled(tester), isTrue);
    expect(find.descendant(of: _button, matching: find.text(S.newMeeting)), findsOneWidget);

    await tester.pump(NudgeHint.total);
    await tester.pumpAndSettle();
  });

  testWidgets('should not nudge when the year has activity or is closed', (tester) async {
    await _openHome(tester, _containerWithActivity(hasActivity: true));

    expect(_nudgeOf(tester).active, isFalse);

    // Unmounts the tree so Riverpod's zero-length dispose timer fires before the next step.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    await _openHome(
      tester,
      _containerWithActivity(
        hasActivity: false,
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      ),
    );

    expect(_nudgeOf(tester).active, isFalse);
    expect(find.descendant(of: _button, matching: find.text(S.yearClosedShort)), findsOneWidget);

    // Unmounts the tree so Riverpod's zero-length dispose timer fires before the next step.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
