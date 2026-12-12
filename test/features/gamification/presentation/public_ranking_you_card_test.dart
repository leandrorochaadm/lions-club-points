import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show Reveal;

import '../../../helpers/meeting_streak_fakes.dart';
import '../../../helpers/member_whatsapp_fakes.dart';
import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _lastYear = LionsYear(2025);
const _slug = 'modelo-7k2m';
const _otherSlug = 'outro-clube-9x1p';

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Pedro Lima',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

const _mariaId = 'm1';
const _joaoId = 'm3';
const _presidentId = 'president';

/// João is 3rd. President and secretary of the year are not in the list: the
/// repository already leaves them out.
const _scores = [
  MemberScore(memberId: _mariaId, fullName: 'Maria Silva', points: 120, participations: 12),
  MemberScore(memberId: 'm2', fullName: 'Ana Costa', points: 115, participations: 11),
  MemberScore(memberId: _joaoId, fullName: 'João Pereira', points: 90, participations: 9),
  MemberScore(memberId: 'm4', fullName: 'Carlos Souza', points: 40, participations: 4),
];

MemberAccess _accessOf(String memberId, {String clubSlug = _slug}) => MemberAccess(
  id: 'ma-$memberId',
  clubId: 'c1',
  memberId: memberId,
  whatsApp: '69999990009',
  createdAt: DateTime(2026, 8, 1),
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: clubSlug,
  memberName: 'Associado',
);

Ranking _rankingOf(LionsYear year, {bool hasActivity = true}) =>
    Ranking.from(year: year, scores: _scores, status: YearStatus.open(year), hasActivity: hasActivity);

ProviderContainer _container({
  bool signedIn = true,
  MemberAccess? access,
  LionsYear year = _year,
  List<LionsYear> years = const [_year],
  Future<Ranking> Function()? ranking,
  FakeMeetingStreakRepository? streak,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    meetingStreakRepositoryProvider.overrideWithValue(streak ?? FakeMeetingStreakRepository()),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    isSignedInProvider.overrideWithValue(signedIn),
    myMemberAccessProvider.overrideWith((ref) async => access),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => years),
    publicRankingProvider(_slug, year).overrideWith(
      (ref) => ranking != null ? ranking() : Future.value(_rankingOf(year, hasActivity: years.contains(year))),
    ),
  ],
);

Finder get _card => find.byKey(GamificationKeys.youCard);

Finder _inCard(String text) => find.descendant(of: _card, matching: find.text(text));

/// Mounts the public ranking inside a real router, the way the app opens it.
///
/// With [pushedFromHome] the ranking is pushed over a home screen (the member
/// home); without it, the ranking is the first screen (the club link).
Future<void> _pumpRanking(
  WidgetTester tester,
  ProviderContainer container, {
  LionsYear year = _year,
  bool pushedFromHome = false,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);

  final rankingPath = Routes.toPublicRanking(_slug, year.label);
  final router = GoRouter(
    initialLocation: pushedFromHome ? '/' : rankingPath,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(onPressed: () => context.push(rankingPath), child: const Text('abrir ranking')),
        ),
      ),
      GoRoute(
        path: Routes.publicRanking,
        builder: (context, state) => PublicRankingPage(slug: _slug, year: year),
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

  if (pushedFromHome) {
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir ranking'));
  }
}

void main() {
  group('PublicRankingPage You card', () {
    // REQ-076: João signed in, 3rd in the current year's ranking: 1 You card with "3rd place"
    testWidgets('should show 1 You card with "3º lugar" to João', (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId)));
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_inCard('3º lugar'), findsOneWidget);
    });

    // REQ-076: João opens last year's ranking: 0 You cards
    testWidgets('should not show the You card on last year ranking', (tester) async {
      await _pumpRanking(
        tester,
        _container(access: _accessOf(_joaoId), year: _lastYear, years: const [_year, _lastYear]),
        year: _lastYear,
      );
      await tester.pumpAndSettle();

      expect(_card, findsNothing);
    });

    // REQ-076: president of the year opens the ranking: 0 You cards
    testWidgets('should not show the You card to the president of the year', (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_presidentId)));
      await tester.pumpAndSettle();

      expect(_card, findsNothing);
    });

    // REQ-076: visitor not signed in opens the club link: 0 You cards
    testWidgets('should not show the You card when nobody is signed in', (tester) async {
      await _pumpRanking(tester, _container(signedIn: false, access: _accessOf(_joaoId)));
      await tester.pumpAndSettle();

      expect(_card, findsNothing);
      expect(find.byKey(GamificationKeys.youCardSkeleton), findsNothing);
    });

    // REQ-076: year with no participation yet: 0 You cards
    testWidgets('should not show the You card on a year with no participation', (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId), years: const []));
      await tester.pumpAndSettle();

      expect(_card, findsNothing);
    });

    // REQ-076: Maria signed in, João in 3rd: Maria sees her own position, 0 cards with João's position
    testWidgets("should show Maria's own position, never João's", (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_mariaId)));
      await tester.pumpAndSettle();

      expect(_card, findsOneWidget);
      expect(_inCard('1º lugar'), findsOneWidget);
      expect(_inCard('3º lugar'), findsNothing);
      expect(_inCard('João Pereira'), findsNothing);
    });

    // REQ-076: the You card shows only on the ranking of the member's own club
    testWidgets("should not show the You card on another club's ranking", (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId, clubSlug: _otherSlug)));
      await tester.pumpAndSettle();

      expect(_card, findsNothing);
    });

    // REQ-076: ranking loading: 1 skeleton of the You card, 0 position numbers
    testWidgets('should show 1 skeleton and no position while the ranking loads', (tester) async {
      final pending = Completer<Ranking>();
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId), ranking: () => pending.future));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(GamificationKeys.youCardSkeleton), findsOneWidget);
      expect(find.byKey(GamificationKeys.youCardPosition), findsNothing);
      expect(find.textContaining('lugar'), findsNothing);
    });

    // REQ-076: João opens the ranking in 3rd place: 1 entrance of the You card
    testWidgets('should enter the You card once', (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId)));
      await tester.pumpAndSettle();

      expect(
        find.ancestor(of: find.byKey(GamificationKeys.youCardPosition), matching: find.byType(Reveal)),
        findsOneWidget,
      );
    });

    // REQ-081: João signed in, meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas" in his You card
    testWidgets('should show "3 reuniões seguidas" inside the You card of João', (tester) async {
      final streak = FakeMeetingStreakRepository()
        ..activities = [
          streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
          streakMeeting('12-08', DateTime(2026, 8, 12), status: AttendanceStatus.approved),
          streakMeeting('05-08', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
        ];
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId), streak: streak));
      await tester.pumpAndSettle();

      expect(find.descendant(of: _card, matching: find.byKey(GamificationKeys.youCardStreak)), findsOneWidget);
      expect(_inCard('3 reuniões seguidas'), findsOneWidget);
      // The streak shows only inside the You card.
      expect(find.text('3 reuniões seguidas'), findsOneWidget);
    });

    // REQ-081: visitor not signed in opens the club link: 0 Streaks (the streak is only inside the You card)
    testWidgets('should not show a streak when nobody is signed in', (tester) async {
      final streak = FakeMeetingStreakRepository()
        ..activities = [streakMeeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved)];
      await _pumpRanking(tester, _container(signedIn: false, access: _accessOf(_joaoId), streak: streak));
      await tester.pumpAndSettle();

      expect(find.byKey(GamificationKeys.youCardStreak), findsNothing);
      expect(find.textContaining('reunião seguida'), findsNothing);
    });

    testWidgets('should show a back arrow when opened from the member home', (tester) async {
      await _pumpRanking(tester, _container(access: _accessOf(_joaoId)), pushedFromHome: true);
      await tester.pumpAndSettle();

      expect(find.byType(BackButton), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('abrir ranking'), findsOneWidget);
    });

    testWidgets('should not show a back arrow when opened from the club link', (tester) async {
      await _pumpRanking(tester, _container(signedIn: false));
      await tester.pumpAndSettle();

      expect(find.byType(BackButton), findsNothing);
    });
  });

  group('StatementPage You card', () {
    // REQ-076: secretary opens João's statement: 0 Streaks (the You card and the streak are only João's own)
    testWidgets("should not show the You card nor a streak on João's statement opened by the secretary", (
      tester,
    ) async {
      const statement = Statement(memberId: _joaoId, memberName: 'João Pereira', year: _year, position: 3, entries: []);

      await pumpApp(
        tester,
        const StatementPage.private(memberId: _joaoId, year: _year),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            memberStatementProvider(_joaoId, _year).overrideWith((ref) async => statement),
            memberWhatsAppRepositoryProvider.overrideWithValue(
              FakeMemberWhatsAppRepository()..result = const Result.success(null),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('João Pereira'), findsWidgets);
      expect(_card, findsNothing);
      expect(find.textContaining('reuniões seguidas'), findsNothing);
      expect(find.textContaining('reunião seguida'), findsNothing);
      expect(find.byKey(GamificationKeys.youCardStreak), findsNothing);
    });
  });
}
