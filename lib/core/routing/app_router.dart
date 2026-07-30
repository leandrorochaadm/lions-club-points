import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/pages/attendance_page.dart';
import 'package:lions_club_points/features/admin/presentation/admin_page.dart';
import 'package:lions_club_points/features/auth/presentation/change_password_page.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_entries_page.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_entry_form_page.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_reasons_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/points_table_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// Roteador do aplicativo.
///
/// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
/// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
/// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
/// alcançar outro clube.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // Entrar e sair precisa reavaliar o redirecionamento.
  final signedIn = ref.watch(isSignedInProvider);

  // A senha inicial é o próprio WhatsApp da pessoa — número que circula no
  // grupo do clube. Enquanto ela não for trocada, nenhum outro endereço é
  // alcançável: é o que impede a senha fraca de virar permanente.
  final mustChangePassword =
      signedIn && ref.watch(authRepositoryProvider).mustChangePassword;

  return GoRouter(
    initialLocation: Routes.home,
    // A decisão mora em `route_guard.dart`, como função pura — é o que permite
    // testá-la sem montar a árvore de widgets de toda tela de destino.
    redirect: (context, state) => redirectFor(
      requested: state.uri,
      signedIn: signedIn,
      mustChangePassword: mustChangePassword,
    ),
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const LoginPage(),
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
            path: _under(Routes.publicRanking, Routes.publicPointsTable),
            builder: (context, state) =>
                PointsTablePage(slug: state.pathParameters['slug']!),
          ),
          GoRoute(
            path: _under(Routes.publicRanking, Routes.publicStatement),
            builder: (context, state) => StatementPage.public(
              slug: state.pathParameters['slug']!,
              year: _yearOrCurrent(state.pathParameters['ano']),
              memberId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),

      // ── Logado ────────────────────────────────────────────────────────────
      // As telas internas são **sub-rotas** de `/clube`, não rotas irmãs: é o
      // que faz `go('/clube/atividades/nova')` empilhar ranking → atividades →
      // nova, em vez de trocar a pilha por uma única página. Sem isso
      // `Navigator.canPop()` é sempre `false` e a seta de voltar nunca aparece
      // — que no iPhone instalado deixa a tela sem saída nenhuma.
      GoRoute(
        path: Routes.club,
        builder: (context, state) => ClubRankingPage(
          year: LionsYear.tryParse(state.uri.queryParameters['ano'] ?? ''),
        ),
        routes: [
          GoRoute(
            path: _under(Routes.club, Routes.members),
            builder: (context, state) => const MembersPage(),
            routes: [
              // Declarado antes de `:id` — trecho literal precisa ganhar do
              // parâmetro na hora de casar o endereço.
              GoRoute(
                path: _under(Routes.members, Routes.pasteMembers),
                builder: (context, state) => const PasteMembersPage(),
              ),
              GoRoute(
                path: _under(Routes.members, Routes.memberStatement),
                builder: (context, state) => StatementPage.private(
                  memberId: state.pathParameters['id']!,
                  year: _yearOrCurrent(state.uri.queryParameters['ano']),
                ),
              ),
            ],
          ),
          GoRoute(
            path: _under(Routes.club, Routes.activities),
            builder: (context, state) => const ActivitiesPage(),
            routes: [
              GoRoute(
                path: _under(Routes.activities, Routes.newActivity),
                builder: (context, state) => const ActivityFormPage(),
              ),
              GoRoute(
                path: _under(Routes.activities, Routes.editActivity),
                builder: (context, state) =>
                    ActivityFormPage(activityId: state.pathParameters['id']),
              ),
              GoRoute(
                path: _under(Routes.activities, Routes.attendance),
                builder: (context, state) =>
                    AttendancePage(activityId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: _under(Routes.club, Routes.bonusEntries),
            builder: (context, state) => const BonusEntriesPage(),
            routes: [
              GoRoute(
                path: _under(Routes.bonusEntries, Routes.newBonusEntry),
                builder: (context, state) => const BonusEntryFormPage(),
              ),
            ],
          ),
          GoRoute(
            path: _under(Routes.club, Routes.activityTypes),
            builder: (context, state) => const ActivityTypesPage(),
          ),
          GoRoute(
            path: _under(Routes.club, Routes.bonusReasons),
            builder: (context, state) => const BonusReasonsPage(),
          ),
          GoRoute(
            path: _under(Routes.club, Routes.accesses),
            builder: (context, state) => const AccessesPage(),
          ),
          GoRoute(
            path: _under(Routes.club, Routes.closeYear),
            builder: (context, state) => const CloseYearPage(),
          ),
        ],
      ),

      // ── Administração da plataforma ───────────────────────────────────────
      GoRoute(
        path: Routes.admin,
        builder: (context, state) => const AdminPage(),
      ),
    ],
    // Endereço inexistente não revela nada sobre o que existe.
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}

/// Trecho de [child] que sobra depois de [parent] — o `path` relativo que a
/// sub-rota espera.
///
/// Existe para que o endereço continue declarado **uma vez** em `Routes`, por
/// inteiro e legível, em vez de ser picado em pedaços aqui.
String _under(String parent, String child) {
  assert(
    child.startsWith('$parent/'),
    'Sub-rota fora do pai: $child não começa com $parent/',
  );
  return child.substring(parent.length + 1);
}

/// Ano em formato inválido (`/2026`, `/abc`) cai no ano em andamento, em vez de
/// virar erro: o link veio de um grupo de WhatsApp, e a pessoa quer ver o
/// ranking.
LionsYear _yearOrCurrent(String? value) =>
    LionsYear.tryParse(value ?? '') ?? LionsYear.fromDate(DateTime.now());

/// Página de "não encontrado".
///
/// Mesma resposta para slug inexistente, clube bloqueado, extrato de quem não
/// concorre e área do administrador — nenhuma delas revela que existe algo ali.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => const AppScaffold(
    title: S.clubNotFoundTitle,
    showBack: false,
    body: EmptyView(
      icon: Icons.search_off,
      title: S.clubNotFoundTitle,
      hint: S.clubNotFoundHint,
    ),
  );
}
