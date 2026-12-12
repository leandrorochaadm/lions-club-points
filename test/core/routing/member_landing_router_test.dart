import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;
import 'package:tekton_core/tekton_core.dart' show AppNavigationBar;

import '../../helpers/attendance_tab_finders.dart';
import '../../helpers/meeting_streak_fakes.dart';
import '../../helpers/member_access_fakes.dart';
import '../../helpers/member_activity_fakes.dart';
import '../../helpers/member_attendance_fakes.dart';
import '../../helpers/poll_response_fakes.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);
const _slug = 'ji-parana';

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: _slug,
  memberName: 'João Silva',
);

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

final _ranking = Ranking.from(
  year: _year,
  scores: const [MemberScore(memberId: 'm1', fullName: 'João Silva', points: 120, participations: 12)],
  status: YearStatus.open(_year),
  hasActivity: true,
);

final _statement = Statement(
  memberId: 'm1',
  memberName: 'João Silva',
  year: _year,
  entries: [StatementEntry(date: DateTime(2026, 8, 5), label: 'Reunião', points: 120)],
);

Session _session() => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: const User(
    id: '00000000-0000-0000-0000-000000000001',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-12-03T00:00:00Z',
  ),
);

/// An open session: only the landing decision is measured.
class _FakeAuth implements AuthRepository {
  _FakeAuth({required this.isMember});

  @override
  final bool isMember;

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  Session? get currentSession => _session();

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

/// João signed in as a member, with the dinner of 20/12 and its poll.
ProviderContainer _memberContainer() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth(isMember: true)),
    isSignedInProvider.overrideWithValue(true),
    nowProvider.overrideWithValue(_now),
    myMemberAccessProvider.overrideWith((ref) async => _access),
    publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => [_year]),
    publicRankingProvider(_slug, _year).overrideWith((ref) async => _ranking),
    meetingStreakRepositoryProvider.overrideWithValue(FakeMeetingStreakRepository()),
    memberTodayProvider.overrideWith((ref) async => _now),
    memberActivityRepositoryProvider.overrideWithValue(
      FakeMemberActivityRepository()..activities = [MemberActivity(activity: dinnerActivity(), poll: dinnerPoll)],
    ),
    memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
    pollResponseRepositoryProvider.overrideWithValue(FakePollResponseRepository()),
    memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()),
  ],
);

/// The president: same kind of session, never a member account.
ProviderContainer _presidentContainer() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth(isMember: false)),
    isSignedInProvider.overrideWithValue(true),
    nowProvider.overrideWithValue(_now),
    currentClubProvider.overrideWith((ref) async => _club),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
    clubRankingProvider(_club.id, _year).overrideWith((ref) async => _ranking),
  ],
);

/// Mounts the app. Without [location], the router stays on its initial location, the sign-in entry.
Future<GoRouter> _pumpApp(WidgetTester tester, ProviderContainer container, {String? location}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);

  // The live dot of a pending item pulses forever, so the screens run with motion reduced.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        routerConfig: router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  if (location != null) router.go(location);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar)).selectedIndex;

void main() {
  group('member landing route', () {
    // REQ-001 C1: João, an approved member, WhatsApp (69) 99999-0001 and the right password: lands on the activities
    // to mark attendance, with 1 marked tab on the bar, Presença
    testWidgets('should land a member on the mark part with the attendance tab marked', (tester) async {
      final router = await _pumpApp(tester, _memberContainer());

      expect(_path(router), '/associado/eventos');
      expect(find.byKey(MemberActivitiesKeys.page), findsOneWidget);
      expect(selectedAttendanceTab(tester), AttendanceTab.mark);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 1);
    });

    // REQ-001 C2: the president lands on the pending approvals, with the Aprovações tab marked
    testWidgets('should land the president on pending approvals without the member bar', (tester) async {
      final router = await _pumpApp(tester, _presidentContainer());

      expect(_path(router), Routes.pendingApprovals);
      expect(find.byKey(BoardShellKeys.bar), findsOneWidget);
      expect(
        tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar)).selectedIndex,
        BoardTab.pendingApprovals.index,
      );
      expect(find.byKey(MemberShellKeys.bar), findsNothing);
    });

    // REQ-001 C3: João, approved, arrived by the poll link of the 20/12 dinner and signs in: the poll of the 20/12
    // dinner opens
    testWidgets('should open the dinner poll when the member arrived by the poll link', (tester) async {
      final location = '${Routes.home}?destino=${Uri.encodeComponent(Routes.toMemberActivityPoll('a1'))}';

      final router = await _pumpApp(tester, _memberContainer(), location: location);

      expect(_path(router), '/associado/eventos/a1/enquete');
      expect(find.byKey(ActivityPollAnswerKeys.page), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 1);
    });
  });
}
