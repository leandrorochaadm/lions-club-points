import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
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
    memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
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

void main() {
  group('poll link route', () {
    // REQ-071 C2: Pedro, without the app on the home screen, taps the same link: opens the poll of the 20/12 dinner in
    // the browser
    testWidgets('should open the poll answer page from the shared poll link', (tester) async {
      final location = Uri.parse(Routes.toMemberActivityPollLink(AppConfig.publicHost, 'a1')).path;

      final router = await _pumpApp(tester, _memberContainer(), location);

      expect(_path(router), Routes.toMemberActivityPoll('a1'));
      expect(find.byKey(ActivityPollAnswerKeys.page), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ActivityPollAnswerKeys.activityDates),
          matching: find.textContaining('20/12'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
    });
  });
}
