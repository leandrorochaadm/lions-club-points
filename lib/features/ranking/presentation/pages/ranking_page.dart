import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/install_banner.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/approval_reminder_opt_in_card.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/iphone_install_guide_card.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/club/presentation/widgets/club_menu.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_approvals_count_card.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/export_year.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/officer_ranking_banner.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_header.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// Height kept for the ranking list, however tall the cards above it are.
const double _minListHeight = AppTheme.listRowHeight * 2;

/// **O ranking é a tela principal do sistema**, logado ou não.
///
/// Não existe painel de entrada separado: quem entra cai no ranking do próprio
/// clube, e as ações aparecem em volta dele. O visitante vê a mesma tela sem o
/// menu, sem copiar, sem planilha e sem "nova reunião".
class PublicRankingPage extends ConsumerWidget {
  const PublicRankingPage({required this.slug, required this.year, super.key});

  final String slug;
  final LionsYear year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(publicClubProvider(slug));

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(publicClubProvider(slug)),
      data: (club) => _RankingScaffold(
        clubName: club.shortName,
        year: year,
        years: ref.watch(publicClubYearsProvider(slug)),
        ranking: ref.watch(publicRankingProvider(slug, year)),
        onRetry: () => ref.invalidate(publicRankingProvider(slug, year)),
        onSelectYear: (selected) => context.go(Routes.toPublicRanking(slug, selected.label)),
        onOpenPointsTable: () => context.go(Routes.toPublicPointsTable(slug, year.label)),
        onTapMember: (entry) => context.go(
          Routes.toPublicStatement(slug, year.label, entry.memberId),
        ),
      ),
      loading: const _RankingLoading(),
    );
  }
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

class _RankingScaffold extends ConsumerWidget {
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

  bool get _isSignedIn => club != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: RankingTitle(clubName: clubName, year: year),
        automaticallyImplyLeading: false,
        actions: [
          YearSelector(
            years: years.value ?? [year],
            selected: year,
            onChanged: onSelectYear,
          ),
          if (_isSignedIn)
            Builder(
              builder: (context) => IconButton(
                key: RankingKeys.menuButton,
                icon: const Icon(Icons.menu),
                tooltip: 'Menu',
                onPressed: Scaffold.of(context).openDrawer,
              ),
            ),
        ],
      ),
      drawer: _isSignedIn ? const ClubMenu() : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.maxContentWidth),
          child: AsyncView(
            value: ranking,
            onRetry: onRetry,
            loading: const _RankingLoading(),
            data: (ranking) => LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  // The cards above the list scroll on their own when the screen is short, so the list keeps some room.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: math.max(0, constraints.maxHeight - _minListHeight)),
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        children: [
                          // O convite de instalação aparece no primeiro acesso pelo
                          // celular, na tela mais aberta do sistema.
                          const InstallBanner(),
                          // REQ-040: only the signed-in board, never instead of the count.
                          if (_isSignedIn) const IphoneInstallGuideCard(),
                          // REQ-039: only the signed-in board, only on a phone that can receive it.
                          if (_isSignedIn) const ApprovalReminderOptInCard(),
                          // REQ-038: only the signed-in board sees it.
                          if (_isSignedIn) const PendingApprovalsCountCard(),
                          YearStatusBanner(status: ranking.status),
                          // Só no acesso logado: no endereço público não há "você".
                          if (club case final club?) _OfficerBanner(clubId: club.id, ranking: ranking),
                          Padding(
                            padding: const EdgeInsets.all(AppTheme.screenPadding),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                key: RankingKeys.pointsTableButton,
                                onPressed: onOpenPointsTable,
                                child: const Text(S.pointsTable),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    // **A tela não decide por que não há lista** — pergunta ao
                    // domínio e escolhe o widget. A única escolha que sobra aqui
                    // é de apresentação: qual das duas dicas do ranking vazio
                    // serve a quem está olhando.
                    child: switch (ranking.blank) {
                      RankingBlank.noMembers => EmptyView(
                        icon: Icons.emoji_events_outlined,
                        title: S.rankingEmptyTitle,
                        hint: _isSignedIn ? S.rankingEmptyHintForClub : S.rankingEmptyHintPublic,
                      ),
                      RankingBlank.yearWithoutActivity => _YearWithoutActivity(
                        year: year,
                        years: years.value ?? const [],
                        onSelectYear: onSelectYear,
                      ),
                      RankingBlank.none => RankingList(
                        key: RankingKeys.list,
                        ranking: ranking,
                        onTapMember: onTapMember,
                        footer: Padding(
                          padding: const EdgeInsets.all(AppTheme.screenPadding),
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
      ),
      bottomNavigationBar: _isSignedIn ? _ClubActions(club: club!, year: year, ranking: ranking.value) : null,
    );
  }
}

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
  /// Trava de uma vez por tela viva. O `sawOfficerNotice` só vira `true`
  /// depois da ida ao servidor, e sem isto o diálogo se abriria de novo a cada
  /// reconstrução acontecida nesse intervalo.
  bool _asked = false;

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

    if (!_asked && !ref.watch(authRepositoryProvider).sawOfficerNotice) {
      _asked = true;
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
        padding: const EdgeInsets.all(AppTheme.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppTheme.space16),
            Text(
              S.yearWithoutActivity(year.label),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.space8),
            Text(
              others.isEmpty ? S.noYearWithActivity : S.availableYears,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: AppTheme.space16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppTheme.space8,
                runSpacing: AppTheme.space8,
                children: [
                  for (final other in others)
                    ActionChip(
                      key: RankingKeys.yearChip(other.label),
                      label: Text(other.label),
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

/// Ações de quem lança, na parte de baixo — ao alcance do polegar.
///
/// "Nova reunião" é o caminho mais usado do sistema e por isso ocupa a largura
/// inteira: escolhe o tipo, cadastra o Evento de hoje e fica na tela (REQ-060).
class _ClubActions extends ConsumerStatefulWidget {
  const _ClubActions({required this.club, required this.year, this.ranking});

  final Club club;
  final LionsYear year;
  final Ranking? ranking;

  @override
  ConsumerState<_ClubActions> createState() => _ClubActionsState();
}

class _ClubActionsState extends ConsumerState<_ClubActions> {
  bool _creating = false;

  Future<void> _copyToWhatsApp() async {
    final ranking = widget.ranking;
    if (ranking == null) return;

    final text = ref.watch(buildShareTextProvider)(
      ranking: ranking,
      clubName: widget.club.name,
      link: Routes.shareLink(AppConfig.publicHost, widget.club.slug),
      updatedAt: ref.read(nowProvider),
    );
    // O navegador pode recusar a área de transferência (permissão negada,
    // contexto não seguro). Quem trata é `copyToClipboard`, que também mostra o
    // texto para copiar à mão — antes daqui saía só um aviso, e o ranking
    // ficava fora de alcance.
    if (!mounted) return;
    await copyToClipboard(context, text, successMessage: S.copiedToClipboard);

    // Primeira etapa do funil de alcance público: o link sai daqui para o grupo
    // do WhatsApp, e o que vem depois são os `$pageview` do visitante.
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted) ref.read(telemetryProvider).track(AppEvent.linkCopied);
  }

  // REQ-060
  Future<void> _newMeeting() async {
    if (_creating) return;
    // Locked before the first await: a double tap must not create two meetings.
    setState(() => _creating = true);
    try {
      await _registerTodaysMeeting();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _registerTodaysMeeting() async {
    final types = await ref.read(startQuickMeetingProvider).offeredTypes(widget.club.id);
    if (!mounted) return;
    switch (types) {
      case Failed(:final failure):
        showDone(context, failure.message);
      case Success(:final value):
        final type = await _chooseMeetingType(context, value);
        if (type == null || !mounted) return;

        // Read once, so the day checked for duplicates is the day saved.
        final now = ref.read(nowProvider);
        if (!await _confirmDuplicateMeeting(type, now) || !mounted) return;

        final result = await ref
            .read(startQuickMeetingProvider)
            .forType(clubId: widget.club.id, type: type, now: now, timeZone: widget.club.timeZone);
        if (!mounted) return;
        switch (result) {
          case Success():
            ref.read(telemetryProvider).track(AppEvent.quickMeetingCreated);
            ref.invalidate(clubActivitiesProvider);
            showDone(context, S.quickMeetingCreated);
          case Failed(:final failure):
            showDone(context, failure.message);
        }
    }
  }

  /// Asks before repeating a meeting of the same type today. True means it may be created.
  // REQ-056
  Future<bool> _confirmDuplicateMeeting(ActivityType type, DateTime now) async {
    final today = widget.club.timeZone.localDateOf(now);
    final search = await ref.read(findDuplicateActivityProvider)(
      clubId: widget.club.id,
      activityTypeId: type.id,
      startDate: today,
      endDate: today,
    );
    if (!mounted) return false;
    // A failed search does not block creating: this is only a warning.
    if (search.valueOrNull == null) return true;
    return confirmAction(
      context,
      title: S.duplicateActivityTitle,
      message: S.duplicateActivityWarning,
      confirmLabel: S.saveAnyway,
    );
  }

  @override
  Widget build(BuildContext context) {
    final closed = widget.ranking?.status.isClosed ?? false;

    return Material(
      elevation: 1,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // O rótulo é o completo, não "Copiar": ele precisa dizer que a
              // ação é copiar — não compartilhar nem enviar — e para onde o
              // texto vai. Por isso os dois botões ficam empilhados: o rótulo
              // inteiro não cabe ao lado da planilha em 360 px.
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: RankingKeys.copyButton,
                  onPressed: widget.ranking == null ? null : _copyToWhatsApp,
                  icon: const Icon(Icons.content_copy),
                  label: const Text(S.copyToWhatsApp),
                ),
              ),
              const SizedBox(height: AppTheme.space8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: RankingKeys.downloadButton,
                  onPressed: widget.ranking == null ? null : () => exportYear(context, ref, widget.club, widget.year),
                  child: const Text(S.downloadSheet),
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: RankingKeys.newMeetingButton,
                  // Ano encerrado desabilita o envio **antes** do toque, com o
                  // motivo visível — o secretário não cria a reunião para só
                  // então descobrir que o ano fechou.
                  onPressed: closed || _creating ? null : _newMeeting,
                  child: AnimatedSwitcher(
                    duration: context.duration((motion) => motion.fast),
                    child: _creating
                        ? const SizedBox.square(
                            dimension: AppTheme.space16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(closed ? S.yearClosedShort : S.newMeeting),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks which activity type today's meeting is. Null when dismissed (REQ-060).
Future<ActivityType?> _chooseMeetingType(BuildContext context, List<ActivityType> types) =>
    showModalBottomSheet<ActivityType>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxWidth: AppTheme.maxContentWidth,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (_) => _MeetingTypeSheet(types: types),
    );

class _MeetingTypeSheet extends StatelessWidget {
  const _MeetingTypeSheet({required this.types});

  final List<ActivityType> types;

  @override
  Widget build(BuildContext context) => SafeArea(
    key: RankingKeys.meetingTypeSheet,
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
          child: Text(S.chooseMeetingType, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: AppTheme.space8),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (index, type) in types.indexed)
                StaggeredEntrance(
                  index: index,
                  enabled: true,
                  child: ListTile(
                    key: RankingKeys.meetingTypeOption(type.id),
                    title: Text(type.name),
                    trailing: Text(S.pointsLabel(type.defaultPoints)),
                    onTap: () => Navigator.pop(context, type),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Esqueleto do ranking. A tela não "pula" quando os dados chegam.
class _RankingLoading extends StatelessWidget {
  const _RankingLoading();

  @override
  Widget build(BuildContext context) => const ListSkeleton(rows: 10);
}
