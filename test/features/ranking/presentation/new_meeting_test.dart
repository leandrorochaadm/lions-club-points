import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
        theme: AppTheme.light(),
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

bool _isButtonEnabled(WidgetTester tester) => tester.widget<ButtonStyleButton>(_button).enabled;

void main() {
  // REQ-060: "Nova reunião" opens the activity form, where the board picks the type and the dates
  testWidgets('should open the activity form without asking for the type', (tester) async {
    await _openHome(tester, _clubContainer());

    await tester.tap(_button);
    await tester.pumpAndSettle();

    expect(find.text(_newActivityScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  // REQ-060: going back from the form returns to the home screen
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

  testWidgets('should label the button "Nova reunião"', (tester) async {
    await _openHome(tester, _clubContainer());

    expect(find.descendant(of: _button, matching: find.text('Nova reunião')), findsOneWidget);
  });
}
