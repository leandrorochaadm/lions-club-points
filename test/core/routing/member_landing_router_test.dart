import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;

import '../../helpers/member_access_fakes.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: 'ji-parana',
  memberName: 'João Silva',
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

void main() {
  // REQ-001: João, an approved member, signs in and lands on the member home with 120 points on the statement
  testWidgets('should land a member on /associado showing 120 points', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(_FakeAuth(isMember: true)),
        memberAccessRepositoryProvider.overrideWithValue(
          FakeMemberAccessRepository()..mineResult = Result.success(_access),
        ),
        publicMemberStatementProvider('ji-parana', _year, 'm1').overrideWith((ref) async => _statement),
        nowProvider.overrideWithValue(_now),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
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
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/associado');
    expect(find.descendant(of: find.byKey(RankingKeys.statementTotal), matching: find.text('120')), findsOneWidget);
  });
}
