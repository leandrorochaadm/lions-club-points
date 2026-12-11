import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;

import '../../helpers/access_link_redemption_fakes.dart';
import '../../helpers/club_lookup_fakes.dart';

const _year = LionsYear(2026);
const _whatsApp = '69999990003';
const _password = 'senhanova1';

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
  secretaryName: 'José Prado',
  secretaryWhatsApp: _whatsApp,
  slug: 'modelo-7k2m',
);

Session _session() => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: const User(
    id: '00000000-0000-0000-0000-000000000003',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-12-04T00:00:00Z',
  ),
);

/// The account of the board member: no session until the sign in, and never a member account.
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
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  bool get isMember => false;

  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

void main() {
  group('officer access link landing', () {
    // REQ-072: the secretary gets the president's link and saves (69) 99999-0003 with a new password: signs in with
    // the number and lands on the pending approvals, as on sign-in (REQ-001)
    testWidgets('should land the board on pending approvals after redeeming a link', (tester) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final auth = _FakeAuth();
      final redemption = FakeAccessLinkRedemptionRepository();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          redeemAccessLinkProvider.overrideWithValue(RedeemAccessLink(redemption)),
          nowProvider.overrideWithValue(DateTime(2026, 12, 4, 10)),
          currentClubProvider.overrideWith((ref) async => _club),
          pendingApprovalsProvider.overrideWith((ref) async => const PendingApprovals()),
          myClubAccessProvider(_club.id).overrideWith((ref) async => null),
          clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
          clubRankingProvider(_club.id, _year).overrideWith(
            (ref) async => Ranking.from(
              year: _year,
              scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
              status: YearStatus.open(_year),
              hasActivity: true,
            ),
          ),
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
      router.go(Routes.toAccessLink('', 'tok-sec'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      Future<void> type(Key field, String text) async {
        await tester.ensureVisible(find.byKey(field));
        await tester.enterText(find.descendant(of: find.byKey(field), matching: find.byType(EditableText)), text);
        await tester.pumpAndSettle();
      }

      await type(AccessLinkRedeemKeys.whatsApp, '(69) 99999-0003');
      await type(AccessLinkRedeemKeys.password, _password);
      await type(AccessLinkRedeemKeys.passwordConfirmation, _password);
      await tapVisible(tester, SubmitBarKeys.submit);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(redemption.calls, [(token: 'tok-sec', whatsApp: _whatsApp, password: _password)]);
      expect(auth.calls, [(username: _whatsApp, password: _password)]);
      expect(router.routerDelegate.currentConfiguration.uri.path, Routes.pendingApprovals);
      expect(find.byKey(MemberShellKeys.bar), findsNothing);
      expect(find.byKey(BoardShellKeys.bar), findsOneWidget);
    });
  });
}
