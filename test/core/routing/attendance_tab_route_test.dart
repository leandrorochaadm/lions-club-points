import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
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

final _attendance = Attendance(
  id: 'at1',
  activityId: 'e1',
  memberId: 'm1',
  day: DateTime(2026, 8, 5),
  status: AttendanceStatus.approved,
  activityName: 'Reunião de 5 de agosto',
  points: 10,
);

class _FakeAuth implements AuthRepository {
  @override
  bool get isMember => true;

  @override
  Session? get currentSession => Session(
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

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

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
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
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
    memberAttendanceRepositoryProvider.overrideWithValue(
      FakeMemberAttendanceRepository()..attendances = [_attendance],
    ),
    pollResponseRepositoryProvider.overrideWithValue(FakePollResponseRepository()),
    memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()),
  ],
);

Future<GoRouter> _pumpApp(WidgetTester tester, ProviderContainer container, String location) async {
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
  router.go(location);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _tapTab(WidgetTester tester, AttendanceTab tab) async {
  await tester.tap(attendanceTabOption(tab));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar)).selectedIndex;

void _expectMarkPart(WidgetTester tester, GoRouter router) {
  expect(_path(router), '/associado/eventos');
  expect(find.byKey(MemberActivitiesKeys.page), findsOneWidget);
  expect(find.text('Eventos para marcar presença'), findsOneWidget);
  expect(selectedAttendanceTab(tester), AttendanceTab.mark);
  expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
  expect(_markedTab(tester), 1);
}

void main() {
  group('attendance tab route', () {
    // REQ-088: João, on Extrato, taps the Presença tab: it opens on Marcar
    testWidgets('should open the mark part when tapping the attendance tab', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado');

      await _tap(tester, MemberShellKeys.attendance);

      _expectMarkPart(tester, router);
    });

    // REQ-088 C2: João, on Presença, taps Minhas: sees his attendances, with 1 marked tab on the bar, Presença
    testWidgets('should show my attendances with the attendance tab marked when tapping Minhas', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/eventos');

      await _tapTab(tester, AttendanceTab.mine);

      expect(_path(router), '/associado/presencas');
      expect(find.byKey(MyAttendancesKeys.page), findsOneWidget);
      expect(find.byKey(MyAttendancesKeys.item('at1')), findsOneWidget);
      expect(selectedAttendanceTab(tester), AttendanceTab.mine);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 1);
    });

    // REQ-088: João, on Minhas, taps Marcar: back to the activities
    testWidgets('should go back to the mark part when tapping Marcar', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/presencas');

      await _tapTab(tester, AttendanceTab.mark);

      _expectMarkPart(tester, router);
    });
  });
}
