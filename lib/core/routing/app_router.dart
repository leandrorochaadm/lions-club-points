import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/observability/telemetry_route_observer.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/tab_switcher.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_redeem_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_club_page.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_page.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/auth/presentation/change_password_page.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/board_profile_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/invite_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/widgets/board_shell.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_home_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_profile_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_points_table_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_statement_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/my_access_page.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_shell.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/points_table_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons;

part 'app_router.g.dart';

/// Roteador do aplicativo.
///
/// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
/// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
/// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
/// alcançar outro clube.
///
/// **É criado uma vez só, e o `refreshListenable` é o que garante isso.**
///
/// Com `ref.watch(isSignedInProvider)` aqui, cada entrada e saída construía um
/// `GoRouter` novo. Trocar o `routerConfig` do `MaterialApp.router` descarta a
/// pilha de navegação inteira e recomeça em [Routes.home] — a tela em uso é
/// desmontada no meio do que estava fazendo.
///
/// O caso real era o cadastro do clube: `RegisterClub` abre a sessão antes de
/// criar o clube, a sessão nova reconstruía o roteador, e o formulário sumia
/// **com a chamada ainda em voo**. O `if (mounted)` engolia o resultado, então
/// nem o erro aparecia — o cadastro falhava em silêncio e a pessoa aterrissava
/// numa sessão sem clube.
///
/// `refreshListenable` faz o que se queria desde o começo: reavalia o
/// [redirectFor] sem recriar coisa alguma.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = _AuthRefresh(ref);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.home,
    // Entrar e sair precisa reavaliar o redirecionamento — sem trocar o
    // roteador por outro.
    refreshListenable: refresh,
    // A decisão mora em `route_guard.dart`, como função pura — é o que permite
    // testá-la sem montar a árvore de widgets de toda tela de destino.
    //
    // O estado é lido **na hora do redirecionamento**, com `ref.read`: um
    // `watch` aqui traria de volta a reconstrução que este arquivo evita.
    redirect: (context, state) {
      final auth = ref.read(authRepositoryProvider);
      final signedIn = auth.currentSession != null;
      return redirectFor(
        requested: state.uri,
        signedIn: signedIn,
        // A senha inicial é o próprio WhatsApp da pessoa — número que circula
        // no grupo do clube. Enquanto ela não for trocada, nenhum outro
        // endereço é alcançável: é o que impede a senha fraca de virar
        // permanente.
        mustChangePassword: signedIn && auth.mustChangePassword,
        isPlatformAdmin: signedIn && auth.isPlatformAdmin,
        isMember: signedIn && auth.isMember,
      );
    },
    routes: [
      GoRoute(
        path: Routes.home,
        // REQ-061
        builder: (context, state) => LoginPage(destination: state.uri.queryParameters[Routes.destinationParam]),
      ),
      // O código vem na consulta, não no caminho: é o formato do link que
      // circula no WhatsApp, e ele precisa sobreviver a ser colado inteiro.
      GoRoute(
        path: Routes.invite,
        builder: (context, state) => InvitePage(code: state.uri.queryParameters['convite']),
      ),
      GoRoute(
        path: Routes.membershipRequest,
        builder: (context, state) => const MembershipRequestPage(),
      ),
      // REQ-015: the token comes in the query, not in the path: it is the format of
      // the link sent on WhatsApp, and it has to survive being pasted whole.
      GoRoute(
        path: Routes.accessLink,
        builder: (context, state) => AccessLinkRedeemPage(token: state.uri.queryParameters['link']),
      ),
      GoRoute(
        path: Routes.registerClub,
        builder: (context, state) => const RegisterClubPage(),
      ),
      GoRoute(
        path: Routes.newPassword,
        builder: (context, state) => const ChangePasswordPage(),
      ),

      // ── Público, por slug ─────────────────────────────────────────────────
      GoRoute(
        path: Routes.publicClub,
        // Endereço curto e divulgável: redireciona para o ano em andamento.
        redirect: (context, state) {
          final slug = state.pathParameters['slug']!;
          final year = LionsYear.fromDate(DateTime.now());
          return Routes.toPublicRanking(slug, year.label);
        },
      ),
      GoRoute(
        path: Routes.publicRanking,
        builder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return PublicRankingPage(
            slug: slug,
            year: _yearOrCurrent(state.pathParameters['ano']),
          );
        },
        routes: [
          GoRoute(
            path: Routes.relativeTo(
              Routes.publicRanking,
              Routes.publicPointsTable,
            ),
            builder: (context, state) => PointsTablePage.public(slug: state.pathParameters['slug']!),
          ),
          GoRoute(
            path: Routes.relativeTo(
              Routes.publicRanking,
              Routes.publicStatement,
            ),
            builder: (context, state) => StatementPage.public(
              slug: state.pathParameters['slug']!,
              year: _yearOrCurrent(state.pathParameters['ano']),
              memberId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),

      // REQ-088: the member bar. One branch per tab, in the order of `MemberTab`: every tab stays alive, and
      // `TabSwitcher` cross-fades between them while the bar stays still.
      StatefulShellRoute(
        builder: (context, state, shell) => _BackToHomeTab(
          shell: shell,
          homeIndex: MemberTab.statement.index,
          child: MemberShell(location: state.uri.path, onTabSelected: (index) => _goTab(shell, index), child: shell),
        ),
        navigatorContainerBuilder: _tabSwitcher,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.memberRanking,
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: MemberRankingPage(year: _yearQuery(state)),
                ),
                routes: [
                  // REQ-088: the points table and the statement opened from the ranking keep the bar.
                  // Declared before `:id`: the literal segment has to win over the parameter.
                  GoRoute(
                    path: Routes.relativeTo(Routes.memberRanking, Routes.memberRankingPointsTable),
                    builder: (context, state) => const MemberRankingPointsTablePage(),
                  ),
                  GoRoute(
                    path: Routes.relativeTo(Routes.memberRanking, Routes.memberRankingStatement),
                    builder: (context, state) =>
                        MemberRankingStatementPage(memberId: state.pathParameters['id']!, year: _yearQuery(state)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.memberActivities,
                pageBuilder: (context, state) =>
                    NoTransitionPage(key: state.pageKey, child: const MemberActivitiesPage()),
                routes: [
                  // REQ-052
                  GoRoute(
                    path: Routes.relativeTo(Routes.memberActivities, Routes.memberActivityPoll),
                    builder: (context, state) => ActivityPollAnswerPage(activityId: state.pathParameters['id']!),
                  ),
                ],
              ),
              // REQ-027
              GoRoute(
                path: Routes.myAttendances,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const MyAttendancesPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.memberHome,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const MemberHomePage()),
              ),
            ],
          ),
          // REQ-089
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.memberProfile,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const MemberProfilePage()),
                routes: [
                  GoRoute(
                    path: Routes.relativeTo(Routes.memberProfile, Routes.myAccess),
                    builder: (context, state) => const MyAccessPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ── Logado ────────────────────────────────────────────────────────────
      // REQ-105: the board bar. One branch per tab, in the order of `BoardTab`. Inside a branch the screens are
      // sub-routes, so `go('/clube/eventos/novo')` stacks Eventos → Novo and the back arrow has somewhere to go —
      // without it, the installed iPhone app had a screen with no way out.
      StatefulShellRoute(
        builder: (context, state, shell) => _BackToHomeTab(
          shell: shell,
          homeIndex: BoardTab.ranking.index,
          child: BoardShell(location: state.uri.path, onTabSelected: (index) => _goTab(shell, index), child: shell),
        ),
        navigatorContainerBuilder: _tabSwitcher,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.pendingApprovals,
                pageBuilder: (context, state) =>
                    NoTransitionPage(key: state.pageKey, child: const PendingApprovalsPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.activities,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const ActivitiesPage()),
                routes: [
                  GoRoute(
                    path: Routes.relativeTo(Routes.activities, Routes.newActivity),
                    builder: (context, state) => const ActivityFormPage(),
                  ),
                  GoRoute(
                    path: Routes.relativeTo(Routes.activities, Routes.editActivity),
                    builder: (context, state) => ActivityFormPage(activityId: state.pathParameters['id']),
                  ),
                  // REQ-067
                  GoRoute(
                    path: Routes.relativeTo(Routes.activities, Routes.activityPollResult),
                    builder: (context, state) => ActivityPollResultPage(activityId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.members,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const MembersPage()),
                routes: [
                  // Declarado antes de `:id` — trecho literal precisa ganhar do
                  // parâmetro na hora de casar o endereço.
                  GoRoute(
                    path: Routes.relativeTo(Routes.members, Routes.pasteMembers),
                    builder: (context, state) => const PasteMembersPage(),
                  ),
                  GoRoute(
                    path: Routes.relativeTo(Routes.members, Routes.memberStatement),
                    builder: (context, state) => StatementPage.private(
                      memberId: state.pathParameters['id']!,
                      year: _yearOrCurrent(state.uri.queryParameters['ano']),
                    ),
                    routes: [
                      // REQ-047
                      GoRoute(
                        path: Routes.relativeTo(Routes.memberStatement, Routes.memberAccessLink),
                        builder: (context, state) => AccessLinkPage(memberId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.club,
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: ClubRankingPage(year: LionsYear.tryParse(state.uri.queryParameters['ano'] ?? '')),
                ),
                routes: [
                  GoRoute(
                    path: Routes.relativeTo(Routes.club, Routes.pointsTable),
                    builder: (context, state) => const PointsTablePage.private(),
                  ),
                ],
              ),
            ],
          ),
          // REQ-106: the screens of the profile items are pushed over the profile, in its branch.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.boardProfile,
                pageBuilder: (context, state) => NoTransitionPage(key: state.pageKey, child: const BoardProfilePage()),
              ),
              GoRoute(path: Routes.activityTypes, builder: (context, state) => const ActivityTypesPage()),
              GoRoute(path: Routes.accesses, builder: (context, state) => const AccessesPage()),
              GoRoute(path: Routes.closeYear, builder: (context, state) => const CloseYearPage()),
            ],
          ),
        ],
      ),

      // ── Administração da plataforma ───────────────────────────────────────
      GoRoute(
        path: Routes.admin,
        builder: (context, state) => const AdminPage(),
        routes: [
          GoRoute(
            path: Routes.relativeTo(Routes.admin, Routes.adminClub),
            builder: (context, state) => AdminClubPage(clubId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
    // Endereço inexistente não revela nada sobre o que existe.
    errorBuilder: (context, state) => const NotFoundPage(),
  );

  // Quem diz "a tela X foi aberta" é este observador, uma vez só — nenhuma tela
  // emite evento próprio de abertura. Ele lê o **padrão** de rota do
  // `routerDelegate`, nunca a URL real.
  final observer = TelemetryRouteObserver(
    router: router,
    telemetry: ref.watch(telemetryProvider),
    // `read`, e não `watch`: observar a sessão aqui recriaria o roteador a cada
    // entrada e saída — que é exatamente o que este arquivo evita.
    isSignedIn: () => ref.read(authRepositoryProvider).currentSession != null,
  )..start();
  ref.onDispose(observer.dispose);

  return router;
}

/// Avisa o `GoRouter` de que o estado da sessão mudou.
///
/// **Duas fontes, porque são dois caminhos diferentes.**
///
/// 1. O fluxo do provedor de autenticação, assinado direto: é o que avisa da
///    entrada e da saída. Escutar um provider derivado daqui não serve — sem
///    ninguém que o observe de fato, ele não é recalculado, e o
///    redirecionamento não reage.
/// 2. `authChangesProvider`, para quem invalida à mão: a tela de troca de
///    senha faz isso, e é assim que [AuthRepository.mustChangePassword] deixa
///    de prender a pessoa na tela de senha nova.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    _stream = ref.read(authRepositoryProvider).changes.listen((_) => notifyListeners());

    _provider = ref.listen(authChangesProvider, (_, _) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _stream;
  late final ProviderSubscription<AsyncValue<AuthState>> _provider;

  @override
  void dispose() {
    _stream.cancel();
    _provider.close();
    super.dispose();
  }
}

/// Ano em formato inválido (`/2026`, `/abc`) cai no ano em andamento, em vez de
/// virar erro: o link veio de um grupo de WhatsApp, e a pessoa quer ver o
/// ranking.
LionsYear _yearOrCurrent(String? value) => LionsYear.tryParse(value ?? '') ?? LionsYear.fromDate(DateTime.now());

/// Página de "não encontrado".
///
/// Mesma resposta para slug inexistente, clube bloqueado, extrato de quem não
/// concorre e área do administrador — nenhuma delas revela que existe algo ali.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: S.clubNotFoundTitle,
    showBack: false,
    body: EmptyView(
      icon: AppIcons.search.regular,
      title: S.clubNotFoundTitle,
      hint: S.clubNotFoundHint,
    ),
  );
}

// REQ-088
/// Lions year of the `?ano=` query; `null` when missing or not a year.
LionsYear? _yearQuery(GoRouterState state) => LionsYear.tryParse(state.uri.queryParameters[Routes.yearQuery] ?? '');

/// Tapping a tab opens it where it was left; tapping the marked tab goes back to its root.
void _goTab(StatefulNavigationShell shell, int index) =>
    shell.goBranch(index, initialLocation: index == shell.currentIndex);

Widget _tabSwitcher(BuildContext context, StatefulNavigationShell shell, List<Widget> children) =>
    TabSwitcher(currentIndex: shell.currentIndex, children: children);

/// The system back on the root of a tab opens the home tab, as the stacked routes did before the branches;
/// on the home tab it leaves the app.
class _BackToHomeTab extends StatelessWidget {
  const _BackToHomeTab({required this.shell, required this.homeIndex, required this.child});

  final StatefulNavigationShell shell;
  final int homeIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: shell.currentIndex == homeIndex,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) shell.goBranch(homeIndex);
    },
    child: child,
  );
}
