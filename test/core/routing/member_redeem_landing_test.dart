import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/preview_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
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
import '../../helpers/access_link_preview_fakes.dart';
import '../../helpers/access_link_redemption_fakes.dart';
import '../../helpers/club_lookup_fakes.dart';
import '../../helpers/meeting_streak_fakes.dart';
import '../../helpers/member_access_fakes.dart';
import '../../helpers/member_activity_fakes.dart';
import '../../helpers/member_attendance_fakes.dart';
import '../../helpers/poll_response_fakes.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);
const _slug = 'ji-parana';
const _digits = '69999990001';
const _password = 'abcdefgh';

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

/// The account of João: no session until the sign in.
class _FakeAuth implements AuthRepository {
  final List<({String username, String password})> calls = [];

  Session? _current;

  @override
  Session? get currentSession => _current;

  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) async {
    calls.add((username: username, password: password));
    _current = _session();
    return const Result<void>.success(null);
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  bool get isMember => true;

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

/// João, who gets in through his access link, with 120 points.
ProviderContainer _memberContainer(_FakeAuth auth, FakeAccessLinkRedemptionRepository redemption) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(auth),
    previewAccessLinkProvider.overrideWithValue(PreviewAccessLink(FakeAccessLinkPreviewRepository())),
    redeemAccessLinkProvider.overrideWithValue(RedeemAccessLink(redemption)),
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

/// Mounts the app and opens the access link.
Future<GoRouter> _pumpApp(WidgetTester tester, ProviderContainer container) async {
  tester.view.physicalSize = const Size(360, 1600);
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
  router.go(Routes.toAccessLink('', 'tok'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return router;
}

/// Fills the form with João's number and password and saves.
Future<void> _redeem(WidgetTester tester) async {
  Future<void> type(Key field, String text) async {
    await tester.ensureVisible(find.byKey(field));
    await tester.enterText(find.descendant(of: find.byKey(field), matching: find.byType(EditableText)), text);
    await tester.pumpAndSettle();
  }

  await type(AccessLinkRedeemKeys.whatsApp, '(69) 99999-0001');
  await type(AccessLinkRedeemKeys.password, _password);
  await type(AccessLinkRedeemKeys.passwordConfirmation, _password);
  await tapVisible(tester, SubmitBarKeys.submit);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar)).selectedIndex;

void main() {
  group('member redeem landing route', () {
    // REQ-015 C1: the access link of João Silva, with 120 points, saved with (69) 99999-0001 and an 8 character
    // password: João gets in and sees 120 points (first part: gets in on the activities to mark attendance)
    testWidgets('should land the member on the mark part after redeeming the access link', (tester) async {
      final auth = _FakeAuth();
      final redemption = FakeAccessLinkRedemptionRepository();
      final router = await _pumpApp(tester, _memberContainer(auth, redemption));

      await _redeem(tester);

      expect(redemption.calls, [(token: 'tok', whatsApp: _digits, password: _password)]);
      expect(auth.calls, [(username: _digits, password: _password)]);
      expect(_path(router), '/associado/eventos');
      expect(find.byKey(MemberActivitiesKeys.page), findsOneWidget);
      expect(_markedTab(tester), 1);
      expect(selectedAttendanceTab(tester), AttendanceTab.mark);
    });

    // REQ-015 C1: the access link of João Silva, with 120 points, saved with (69) 99999-0001 and an 8 character
    // password: João gets in and sees 120 points (second part: sees the 120 points on the statement tab)
    testWidgets('should show the 120 points on the statement tab after redeeming', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(_FakeAuth(), FakeAccessLinkRedemptionRepository()));
      await _redeem(tester);

      await tester.tap(find.byKey(MemberShellKeys.statement));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), '/associado');
      expect(find.descendant(of: find.byKey(RankingKeys.statementTotal), matching: find.text('120')), findsOneWidget);
      expect(_markedTab(tester), 2);
    });
  });
}
