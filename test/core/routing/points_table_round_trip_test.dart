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
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;

/// **O bug que este arquivo trava.** O ranking logado abria a tabela de pontos
/// pela rota **pública** (`/c/:slug/:ano/pontos`). Voltar dali levava ao pai
/// daquele endereço — o ranking público, que é a mesma tela **sem** o botão de
/// menu, sem copiar e sem lançar. Para quem estava usando o sistema, o menu
/// simplesmente desaparecia, e com ele o acesso a todo o resto.
///
/// Nenhum teste pegava: o `pump_app.dart` troca os destinos por telas de
/// marcação, então a volta nunca era exercitada. Por isso aqui monta-se o
/// **roteador de produção**, com sessão, e faz-se a ida e a volta inteiras.
const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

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
  slug: _slug,
);

Session _sessao() => Session(
  accessToken: 'token',
  tokenType: 'bearer',
  user: const User(
    id: '00000000-0000-0000-0000-000000000001',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-07-31T00:00:00Z',
  ),
);

/// Sessão aberta e nada mais: o que se mede é navegação.
class _FakeAuth implements AuthRepository {
  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  Session? get currentSession => _sessao();

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  bool get isMember => false;

  @override
  bool get sawOfficerNotice => true;

  @override
  Future<Result<void>> signOut() async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuth()),
      nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
      currentClubProvider.overrideWith((ref) async => _club),
      myClubAccessProvider(_club.id).overrideWith((ref) async => null),
      clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
      clubRankingProvider(_club.id, _year).overrideWith(
        (ref) async => Ranking.from(
          year: _year,
          scores: const [
            MemberScore(
              memberId: 'm1',
              fullName: 'Maria Silva',
              points: 120,
              participations: 12,
            ),
          ],
          status: YearStatus.open(_year),
          hasActivity: true,
        ),
      ),
      // A tabela logada lê pelo id do clube, não pelo slug: com sessão o clube
      // vem do vínculo, nunca do endereço.
      clubPointsTableProvider(_club.id).overrideWith(
        (ref) async => PointsTable.from(const [
          PointsTableRow(name: 'Reunião ordinária', points: 10),
        ]),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _pumpApp(WidgetTester tester, ProviderContainer container) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        routerConfig: container.read(appRouterProvider),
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
}

String _location(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('voltar da tabela de pontos devolve o ranking logado, com o menu', (tester) async {
    final container = _container();
    await _pumpApp(tester, container);
    final router = container.read(appRouterProvider);
    // REQ-001: the board lands on the pending approvals; the ranking is one tab away (REQ-105).
    router.go(Routes.club);
    await tester.pumpAndSettle();

    // Ponto de partida: o ranking logado, com o menu.
    expect(_location(router), Routes.club);
    expect(find.byKey(RankingKeys.actionsMenu), findsOneWidget);

    await tester.tap(find.byKey(RankingKeys.actionsMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RankingKeys.pointsTableItem));
    await tester.pumpAndSettle();

    // A ida não sai da família logada — é isso que faz a volta funcionar.
    expect(_location(router), Routes.pointsTable);
    expect(find.text('Reunião ordinária'), findsOneWidget);

    await tester.tap(find.byKey(AppScaffoldKeys.backButton));
    await tester.pumpAndSettle();

    // E a volta: o ranking **logado**, com o menu de novo no lugar.
    expect(_location(router), Routes.club);
    expect(find.byKey(RankingKeys.actionsMenu), findsOneWidget);
  });
}
