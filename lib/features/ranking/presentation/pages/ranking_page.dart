import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/install_banner.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/ranking_you_card.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/export_year.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/officer_ranking_banner.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_header.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonSize,
        AppButtonVariant,
        AppChip,
        AppFab,
        AppIcon,
        AppIconPair,
        AppIconSize,
        AppIconView,
        AppIcons,
        AppSizes,
        AppSpacing,
        DelayedReveal,
        HairlineDivider,
        NudgeHint,
        Reveal,
        StateSwitcher,
        ThemeContext,
        ValueSwitcher;

/// Height kept for the ranking list, however tall the cards above it are.
const double _minListHeight = LionsSizes.listRowHeight * 2;

/// **O ranking é a tela principal do sistema**, logado ou não.
///
/// Não existe painel de entrada separado: quem entra cai no ranking do próprio
/// clube, e as ações aparecem em volta dele. O visitante vê a mesma tela sem o
/// menu, sem copiar, sem planilha e sem "nova reunião".
class PublicRankingPage extends ConsumerWidget {
  const PublicRankingPage({required this.slug, required this.year, this.links, super.key});

  final String slug;
  final LionsYear year;

  /// Addresses the ranking opens; without them, the public addresses of [slug].
  final RankingLinks? links;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(publicClubProvider(slug));
    final links = this.links ?? RankingLinks.public(slug);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(publicClubProvider(slug)),
      data: (club) => _RankingScaffold(
        clubName: club.shortName,
        year: year,
        years: ref.watch(publicClubYearsProvider(slug)),
        ranking: ref.watch(publicRankingProvider(slug, year)),
        onRetry: () => ref.invalidate(publicRankingProvider(slug, year)),
        onSelectYear: (selected) => context.go(links.ranking(selected.label)),
        onOpenPointsTable: () => context.go(links.pointsTable(year.label)),
        onTapMember: (entry) => context.go(links.statement(year.label, entry.memberId)),
        // Whoever opened the public link without signing in gets the way to the sign in screen.
        onSignIn: ref.watch(isSignedInProvider) ? null : () => context.go(Routes.home),
        youSlug: slug,
      ),
      loading: const _RankingLoading(),
    );
  }
}

/// Addresses the ranking of [PublicRankingPage] opens, each from the label of the Lions year.
///
/// The visitor gets the public ones; the Ranking tab of the member gets its own, so the bar stays (REQ-088).
class RankingLinks {
  const RankingLinks({required this.ranking, required this.pointsTable, required this.statement});

  /// Public addresses of the club [slug].
  RankingLinks.public(String slug)
    : ranking = ((year) => Routes.toPublicRanking(slug, year)),
      pointsTable = ((year) => Routes.toPublicPointsTable(slug, year)),
      statement = ((year, memberId) => Routes.toPublicStatement(slug, year, memberId));

  /// Addresses inside the Ranking tab of the member.
  // REQ-088
  const RankingLinks.member()
    : ranking = Routes.toMemberRanking,
      pointsTable = Routes.toMemberRankingPointsTable,
      statement = Routes.toMemberRankingStatement;

  final String Function(String year) ranking;
  final String Function(String year) pointsTable;
  final String Function(String year, String memberId) statement;
}

/// Mesma tela, com as ações de quem lança.
class ClubRankingPage extends ConsumerWidget {
  const ClubRankingPage({this.year, super.key});

  /// Ano escolhido no filtro. Sem valor, é o ano em andamento.
  final LionsYear? year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);
    final LionsYear selectedYear = year ?? ref.watch(currentLionsYearProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) => _RankingScaffold(
        clubName: club.shortName,
        year: selectedYear,
        years: ref.watch(clubYearsProvider(club.id)),
        ranking: ref.watch(clubRankingProvider(club.id, selectedYear)),
        onRetry: () => ref.invalidate(clubRankingProvider(club.id, selectedYear)),
        onSelectYear: (selected) => context.go('${Routes.club}?ano=${selected.label}'),
        // A rota logada, não a pública: pela pública, voltar cairia no ranking
        // do visitante — a mesma tela sem o menu.
        onOpenPointsTable: () => context.go(Routes.pointsTable),
        onTapMember: (entry) => context.go(Routes.toMemberStatement(entry.memberId)),
        club: club,
      ),
      loading: const _RankingLoading(),
    );
  }
}

/// Actions of the "⋮" menu of the board ranking, in the order they are shown.
enum _RankingAction { copyToWhatsApp, downloadSheet, pointsTable }

class _RankingScaffold extends ConsumerStatefulWidget {
  const _RankingScaffold({
    required this.clubName,
    required this.year,
    required this.years,
    required this.ranking,
    required this.onRetry,
    required this.onSelectYear,
    required this.onOpenPointsTable,
    required this.onTapMember,
    this.club,
    this.youSlug,
    this.onSignIn,
  });

  final String clubName;
  final LionsYear year;
  final AsyncValue<List<LionsYear>> years;
  final AsyncValue<Ranking> ranking;
  final VoidCallback onRetry;
  final ValueChanged<LionsYear> onSelectYear;
  final VoidCallback onOpenPointsTable;
  final void Function(RankingEntry entry) onTapMember;

  /// Presente só no acesso logado — é o que revela as ações de lançamento.
  final Club? club;

  /// Club of the public ranking, where the signed-in member may see the You
  /// card. Absent on the board's ranking.
  final String? youSlug;

  /// Opens the sign in screen; present only to a visitor of the public ranking.
  final VoidCallback? onSignIn;

  @override
  ConsumerState<_RankingScaffold> createState() => _RankingScaffoldState();
}

/// The board ranking holds its actions here: the copy and the new meeting need `mounted` after the `await`.
class _RankingScaffoldState extends ConsumerState<_RankingScaffold> {
  String get clubName => widget.clubName;
  LionsYear get year => widget.year;
  AsyncValue<List<LionsYear>> get years => widget.years;
  AsyncValue<Ranking> get ranking => widget.ranking;
  VoidCallback get onRetry => widget.onRetry;
  ValueChanged<LionsYear> get onSelectYear => widget.onSelectYear;
  VoidCallback get onOpenPointsTable => widget.onOpenPointsTable;
  void Function(RankingEntry entry) get onTapMember => widget.onTapMember;
  Club? get club => widget.club;
  String? get youSlug => widget.youSlug;

  bool get _isSignedIn => club != null;

  Future<void> _copyToWhatsApp() async {
    final current = ranking.value;
    final club = this.club;
    if (current == null || club == null) return;

    final text = ref.read(buildShareTextProvider)(
      ranking: current,
      clubName: club.name,
      link: Routes.shareLink(AppConfig.publicHost, club.slug),
      updatedAt: ref.read(nowProvider),
    );
    // O navegador pode recusar a área de transferência (permissão negada,
    // contexto não seguro). Quem trata é `copyToClipboard`, que também mostra o
    // texto para copiar à mão.
    if (!mounted) return;
    await copyToClipboard(context, text, successMessage: S.copiedToClipboard);

    // Primeira etapa do funil de alcance público: o link sai daqui para o grupo
    // do WhatsApp, e o que vem depois são os `$pageview` do visitante.
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio,
    // e o `ref` de um `ConsumerState` morto lança.
    if (mounted) ref.read(telemetryProvider).track(AppEvent.linkCopied);
  }

  /// Opens the activity form, where the board picks the type and the dates. The form warns about a repeated
  /// activity (REQ-056) on save. `push`, not `go`: saving or going back returns to this screen.
  // REQ-060
  void _newMeeting() => unawaited(context.push(Routes.newActivity));

  void _onAction(_RankingAction action) {
    final club = this.club;
    if (club == null) return;
    switch (action) {
      case _RankingAction.copyToWhatsApp:
        unawaited(_copyToWhatsApp());
      case _RankingAction.downloadSheet:
        unawaited(exportYear(context, ref, club, year));
      case _RankingAction.pointsTable:
        onOpenPointsTable();
    }
  }

  // The formatter would move the lint exception away from the line it silences.
  // dart format off
  /// "⋮" menu of the board ranking: the secondary actions, each with icon and full text (rule 16).
  Widget _actionsMenu() {
    final loaded = ranking.value != null;
    return PopupMenuButton<_RankingAction>( // ui-lint: ignore UI028 menu of the app bar, rule 16 of CLAUDE.md
      key: RankingKeys.actionsMenu,
      icon: Icon(AppIcons.moreVertical.regular),
      tooltip: S.moreOptions,
      onSelected: _onAction,
      itemBuilder: (context) => [
        _menuItem(_RankingAction.copyToWhatsApp, RankingKeys.copyItem, AppIcons.copy, S.copyToWhatsApp, loaded),
        _menuItem(_RankingAction.downloadSheet, RankingKeys.downloadItem, AppIcons.download, S.downloadSheet, loaded),
        _menuItem(_RankingAction.pointsTable, RankingKeys.pointsTableItem, AppIcons.table, S.pointsTable, true),
      ],
    );
  }
  // dart format on

  PopupMenuItem<_RankingAction> _menuItem(
    _RankingAction action,
    Key key,
    AppIconPair icon,
    String label,
    bool enabled,
  ) => PopupMenuItem(
    key: key,
    value: action,
    enabled: enabled,
    child: Row(
      children: [
        AppIconView(icon),
        const SizedBox(width: AppSpacing.s12),
        Flexible(child: Text(label)),
      ],
    ),
  );

  /// "Nova reunião", the most used path of the board: a floating button, always with its label (rule 16).
  Widget _newMeetingFab() {
    // REQ-107: a closed year disables it before the touch, with the reason in the label.
    final closed = ranking.value?.status.isClosed ?? false;
    // Hint only, REQ-060 and REQ-107 unchanged.
    final nudge = !closed && ranking.value?.hasActivity == false;
    return ValueSwitcher(
      valueKey: closed,
      child: NudgeHint(
        active: nudge,
        child: AppFab.extended(
          key: RankingKeys.newMeetingButton,
          icon: AppIcons.add.regular,
          label: closed ? S.yearClosedShort : S.newMeeting,
          onPressed: closed ? null : _newMeeting,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RankingTitle(clubName: clubName, year: year),
        automaticallyImplyLeading: false,
        // REQ-076: opened from the member home, the ranking leads back to it.
        leading: (ModalRoute.of(context)?.canPop ?? false) ? const BackButton() : null,
        actions: [
          YearSelector(
            years: years.value ?? [year],
            selected: year,
            onChanged: onSelectYear,
          ),
          if (_isSignedIn) _actionsMenu(),
          if (widget.onSignIn case final onSignIn?)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: AppButton(
                key: RankingKeys.signInButton,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                leadingIcon: AppIcons.signIn.regular,
                label: S.signIn,
                onPressed: onSignIn,
              ),
            ),
        ],
      ),
      floatingActionButton: _isSignedIn ? _newMeetingFab() : null,
      // The `Scaffold` is used directly here, so the safe area is set by hand.
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: LionsSizes.maxContentWidth),
            child: Column(
              children: [
                if (youSlug case final slug?) _YouCardSlot(slug: slug, ranking: ranking),
                Expanded(
                  child: AsyncView(
                    value: ranking,
                    onRetry: onRetry,
                    loading: const _RankingLoading(),
                    data: (ranking) => LayoutBuilder(
                      builder: (context, constraints) => Column(
                        children: [
                          // The cards above the list scroll on their own when the screen is short, so the list keeps some room.
                          Reveal(
                            id: 'ranking-banners',
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: math.max(0, constraints.maxHeight - _minListHeight),
                              ),
                              child: SingleChildScrollView(
                                primary: false,
                                child: Column(
                                  children: [
                                    // O convite de instalação aparece no primeiro acesso pelo
                                    // celular, na tela mais aberta do sistema.
                                    const InstallBanner(),
                                    YearStatusBanner(status: ranking.status),
                                    // Só no acesso logado: no endereço público não há "você".
                                    if (club case final club?) _OfficerBanner(clubId: club.id, ranking: ranking),
                                    // On the board ranking the points table is in the app bar menu.
                                    if (!_isSignedIn)
                                      Padding(
                                        padding: const EdgeInsets.all(AppSpacing.s16),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: AppButton(
                                            key: RankingKeys.pointsTableButton,
                                            variant: AppButtonVariant.outline,
                                            expand: true,
                                            onPressed: onOpenPointsTable,
                                            label: S.pointsTable,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const HairlineDivider(),
                          Expanded(
                            // **A tela não decide por que não há lista** — pergunta ao
                            // domínio e escolhe o widget. A única escolha que sobra aqui
                            // é de apresentação: qual das duas dicas do ranking vazio
                            // serve a quem está olhando.
                            child: switch (ranking.blank) {
                              RankingBlank.noMembers => Reveal(
                                id: 'ranking-list',
                                delay: context.motion.staggerInterval,
                                child: EmptyView(
                                  icon: AppIcons.trophy.regular,
                                  title: S.rankingEmptyTitle,
                                  hint: _isSignedIn ? S.rankingEmptyHintForClub : S.rankingEmptyHintPublic,
                                ),
                              ),
                              RankingBlank.yearWithoutActivity => Reveal(
                                id: 'ranking-list',
                                delay: context.motion.staggerInterval,
                                child: _YearWithoutActivity(
                                  year: year,
                                  years: years.value ?? const [],
                                  onSelectYear: onSelectYear,
                                ),
                              ),
                              RankingBlank.none => RankingList(
                                key: RankingKeys.list,
                                ranking: ranking,
                                onTapMember: onTapMember,
                                footer: Padding(
                                  // The board ranking keeps the last row and this line clear of the floating button.
                                  padding: EdgeInsets.fromLTRB(
                                    AppSpacing.s16,
                                    AppSpacing.s16,
                                    AppSpacing.s16,
                                    AppSpacing.s16 + (_isSignedIn ? AppSizes.fab + AppSpacing.s16 : 0),
                                  ),
                                  child: Text(
                                    S.updatedAt(Fmt.dateTime(ref.watch(nowProvider))),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the You card slot shows.
enum _YouCardState { loading, ready }

/// The You card at the top of the public ranking: only to the signed-in member
/// of this club, and only with their own position.
// REQ-076
class _YouCardSlot extends ConsumerWidget {
  const _YouCardSlot({required this.slug, required this.ranking});

  final String slug;
  final AsyncValue<Ranking> ranking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isSignedInProvider)) return const SizedBox.shrink();
    final access = ref.watch(myMemberAccessProvider).value;
    if (access == null || access.clubSlug != slug) return const SizedBox.shrink();

    final current = ranking.value;
    final neighborhood = current == null
        ? null
        : RankingNeighborhood.of(
            ranking: current,
            memberId: access.memberId,
            currentYear: ref.watch(currentLionsYearProvider),
          );
    if (current != null && neighborhood == null) return const SizedBox.shrink();
    if (current == null && !ranking.isLoading) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
      child: StateSwitcher(
        state: neighborhood == null ? _YouCardState.loading : _YouCardState.ready,
        child: neighborhood == null ? const RankingYouCardSkeleton() : RankingYouCard(neighborhood: neighborhood),
      ),
    );
  }
}

/// Members already interrupted by the officer notice in this app session.
///
/// Session-scoped, not widget-scoped: the ranking page is rebuilt every time
/// the user comes back from another tab (Profile included). `sawOfficerNotice`
/// may still read `false` then — the save failed, or the demo never saves —
/// and a widget-level flag reopened the dialog on every return. Keyed by
/// member so another officer signing in on the same device is still asked.
///
/// A plain mutable set on purpose: it is written during `build`, where a
/// notifier would throw, and nothing needs to rebuild when it changes.
final _officerNoticeAskedProvider = Provider<Set<String>>((ref) => <String>{});

/// Decide se a faixa do dirigente aparece — perguntando, não deduzindo.
///
/// A condição é do domínio (`ranking.excludes`), e o cargo vem do acesso da
/// própria sessão. Enquanto o acesso não chegou, nada aparece: uma faixa que
/// pisca no carregamento chama mais atenção do que a informação merece.
///
/// **Também é aqui que o aviso do primeiro acesso nasce**, e não numa etapa do
/// login: é este o ponto em que se sabe as duas coisas ao mesmo tempo — que a
/// pessoa está no cargo e que ela ficou de fora deste ranking. No login,
/// nenhuma das duas está em mãos ainda.
class _OfficerBanner extends ConsumerStatefulWidget {
  const _OfficerBanner({required this.clubId, required this.ranking});

  final String clubId;
  final Ranking ranking;

  @override
  ConsumerState<_OfficerBanner> createState() => _OfficerBannerState();
}

class _OfficerBannerState extends ConsumerState<_OfficerBanner> {
  Future<void> _acknowledge(ClubRole role) async {
    await showOfficerNotice(context, role: role, mustAcknowledge: true);
    // A falha ao gravar é engolida de propósito: o pior que acontece é o aviso
    // voltar no próximo acesso, e travar a tela por causa disso seria pior do
    // que mostrá-lo duas vezes. Ver `markOfficerNoticeSeen`.
    await ref.read(authRepositoryProvider).markOfficerNoticeSeen();
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted) ref.read(telemetryProvider).track(AppEvent.officerNoticeConfirmed);
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(myClubAccessProvider(widget.clubId)).value;
    if (access == null || !widget.ranking.excludes(access.memberId)) {
      return const SizedBox.shrink();
    }

    final asked = ref.read(_officerNoticeAskedProvider);
    if (!asked.contains(access.memberId) && !ref.watch(authRepositoryProvider).sawOfficerNotice) {
      asked.add(access.memberId);
      // Depois do quadro: abrir diálogo durante o `build` derruba a árvore.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _acknowledge(access.role);
      });
    }

    return OfficerRankingBanner(role: access.role);
  }
}

/// Ano leonístico em que o clube não lançou nada.
///
/// É o caso que os requisitos descrevem em "Quando dá errado": alguém abre o
/// endereço de um ano vazio. Sem este aviso, a tela devolvia a lista inteira do
/// clube zerada — que se lê como apuração errada, e não como ano sem
/// movimento.
///
/// Os anos existentes vêm como botões, e não só na lista suspensa do topo: quem
/// chegou por um link errado precisa de uma saída no meio da tela, onde está
/// olhando.
class _YearWithoutActivity extends StatelessWidget {
  const _YearWithoutActivity({
    required this.year,
    required this.years,
    required this.onSelectYear,
  });

  final LionsYear year;
  final List<LionsYear> years;
  final ValueChanged<LionsYear> onSelectYear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // O ano aberto não é oferta: já é onde a pessoa está.
    final others = years.where((other) => other != year).toList();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.calendar.regular, size: AppIconSize.xlarge),
            const SizedBox(height: AppSpacing.s16),
            Text(
              S.yearWithoutActivity(year.label),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              others.isEmpty ? S.noYearWithActivity : S.availableYears,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final other in others)
                    AppChip(
                      key: RankingKeys.yearChip(other.label),
                      label: other.label,
                      onPressed: () => onSelectYear(other),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Esqueleto do ranking. A tela não "pula" quando os dados chegam.
class _RankingLoading extends StatelessWidget {
  const _RankingLoading();

  @override
  Widget build(BuildContext context) => const DelayedReveal(child: ListSkeleton(rows: 10));
}
