import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/menu_entry.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/tappable_row.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppFab,
        AppIcons,
        AppSizes,
        AppSpacing,
        HairlineDivider,
        Reveal,
        Skeleton,
        SkeletonBox,
        StaggeredEntrance,
        ThemeContext,
        ValueSwitcher,
        showAppBottomSheet;

/// Participações do ano leonístico.
class ActivitiesPage extends ConsumerWidget {
  const ActivitiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);
    final year = ref.watch(currentLionsYearProvider);

    return AppScaffold(
      title: S.activitiesTitle,
      // REQ-105: a tab of the board bar has no back arrow.
      showBack: false,
      // Creating a record is always a floating button (rule 16 of `CLAUDE.md`).
      floatingActionButton: AppFab.extended(
        key: ActivitiesKeys.addButton,
        icon: AppIcons.add.regular,
        label: S.newActivity,
        onPressed: () => context.push(Routes.newActivity),
      ),
      body: AsyncView(
        key: ActivitiesKeys.clubAsyncView,
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final activities = ref.watch(clubActivitiesProvider(club.id, year));
          return AsyncView(
            key: ActivitiesKeys.listAsyncView,
            value: activities,
            onRetry: () => ref.invalidate(clubActivitiesProvider(club.id, year)),
            data: (activities) => activities.isEmpty
                ? EmptyView(
                    key: ActivitiesKeys.emptyAddAction,
                    icon: AppIcons.calendar.regular,
                    title: S.activitiesEmptyTitle,
                    hint: S.activitiesEmptyHint,
                    actionLabel: S.newActivity,
                    onAction: () => context.go(Routes.newActivity),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: Reveal(
                          id: 'activities-header',
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ValueSwitcher(
                              valueKey: activities.length,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${year.label} · '
                                '${S.activitiesCount(activities.length)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const HairlineDivider(),
                      Expanded(
                        child: ListView.separated(
                          key: ActivitiesKeys.list,
                          // Keeps the last row clear of the floating button.
                          padding: const EdgeInsets.only(bottom: AppSizes.fab + AppSpacing.s16),
                          itemCount: activities.length,
                          separatorBuilder: (_, _) => const HairlineDivider(),
                          itemBuilder: (context, index) => StaggeredEntrance(
                            key: ValueKey(activities[index].id),
                            index: index,
                            enabled: true,
                            child: _ActivityRow(clubId: club.id, activity: activities[index]),
                          ),
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.clubId, required this.activity});

  /// Necessário para ler os presentes na ficha: a busca é por clube, e a
  /// participação sozinha não diz de qual.
  final String clubId;
  final Activity activity;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    // REQ-074: the confirmation says how many members lose points, how many each
    // one loses, and that the cancellation cannot be undone.
    final confirmed = await confirmAction(
      context,
      title: activity.name,
      message:
          '${S.cancelActivityImpact(activity.attendanceCount, activity.points)}'
          '\n\n${S.cancelActivityConfirmation}',
      confirmLabel: S.confirmCancelActivity,
      holdLabel: S.holdToCancelActivity,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(cancelActivityProvider)(activity.id);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.read(telemetryProvider).track(AppEvent.participationCanceled);
        ref.invalidate(clubActivitiesProvider);
        ref.invalidate(clubRankingProvider);
        // REQ-054
        ref.invalidate(pendingApprovalsProvider);
      case Failed(:final failure):
        showProblem(context, failure.message);
    }
  }

  /// A terceira linha: o **tipo**, e depois a observação — ou a causa global,
  /// quando não há observação.
  ///
  /// O tipo está sempre aqui, e é o que o nome deixou de dizer: o formulário não
  /// semeia mais o nome com o nome do tipo, então 'Reunião de novembro' não
  /// revela mais sozinha se valeu como reunião ordinária ou como evento — e é o
  /// tipo que decide os pontos.
  String get _secondLine {
    final extra = activity.note ?? activity.globalCauseName;
    return extra == null ? activity.typeName : '${activity.typeName} · $extra';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return TappableRow(
      // A linha inteira abre a ficha: em 360 px o `⋮` é um alvo pequeno, e a
      // observação aqui vem cortada em uma linha — a ficha é onde ela cabe.
      onTap: () => _showDetails(
        context,
        clubId: clubId,
        activity: activity,
        onEdit: () => context.go(Routes.toEditActivity(activity.id)),
        onSeePoll: () => context.go(Routes.toActivityPollResult(activity.id)), // REQ-067
        onCancel: () => _cancel(context, ref),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            activity.name,
            style: theme.textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            // Cancelada aparece **em palavra**, nunca só em cor.
            activity.isCanceled
                ? '${_dateLabel(activity, Fmt.dayMonth)} · ${activity.points} '
                      '${S.pointsShort} · ${S.canceled}'
                : '${_dateLabel(activity, Fmt.dayMonth)} · '
                      '${S.activitySubtitle(activity.points, activity.attendanceCount)}',
            style: theme.textTheme.bodySmall,
          ),
          // A terceira linha: o tipo, e a observação (ou a causa) depois dele.
          // Uma linha só, truncada: a observação pode ser longa, e a lista é de
          // relance — quem quer o texto inteiro toca e abre a ficha.
          Text(
            _secondLine,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        key: ActivitiesKeys.menu(activity.id),
        icon: Icon(AppIcons.moreVertical.regular),
        // Sem item de presença: marcar presença **é** editar a participação, no
        // mesmo formulário em que ela foi lançada. Dois itens de menu levando à
        // mesma tela só fariam o secretário escolher entre sinônimos.
        onSelected: (value) => switch (value) {
          'edit' => context.go(Routes.toEditActivity(activity.id)),
          _ => _cancel(context, ref),
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            key: ActivitiesKeys.menuEdit(activity.id),
            value: 'edit',
            child: MenuEntry(icon: AppIcons.edit.regular, label: S.edit),
          ),
          if (activity.canBeCanceled)
            PopupMenuItem(
              key: ActivitiesKeys.menuCancel(activity.id),
              value: 'cancel',
              child: MenuEntry(icon: AppIcons.close.regular, label: S.cancelActivity),
            ),
        ],
      ),
    );
  }
}

// REQ-051: a single-day activity shows one date; a longer one shows the range.
String _dateLabel(Activity activity, String Function(DateTime) format) => activity.days.length <= 1
    ? format(activity.startDate)
    : S.activityDateRange(format(activity.startDate), format(activity.endDate));

/// Ficha da participação: mostra o que a linha corta e reúne as duas ações.
///
/// **É onde a observação aparece inteira e os presentes aparecem por nome.** Na
/// lista a observação vem truncada em uma linha e os presentes viram um número
/// ('38 participantes'); aqui não há corte.
///
/// A folha **acompanha o conteúdo**: com dois presentes ela é baixa; passando do
/// teto de altura, ela para de crescer e o miolo rola — cabeçalho e botões ficam
/// parados, porque são eles que dizem de qual participação se está falando e
/// como sair dela.
Future<void> _showDetails(
  BuildContext context, {
  required String clubId,
  required Activity activity,
  required VoidCallback onEdit,
  required VoidCallback onSeePoll,
  required VoidCallback onCancel,
}) {
  return showAppBottomSheet<void>(
    context,
    builder: (sheetContext) => ConstrainedBox(
      // **Teto, não altura.** `maxHeight` deixa a folha encolher até o tamanho
      // do conteúdo — clube de dois presentes não abre uma folha de tela cheia
      // com o rodapé lá embaixo. Acima do teto, quem rola é só o miolo.
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85),
      child: _DetailsSheet(
        clubId: clubId,
        activity: activity,
        onEdit: onEdit,
        onSeePoll: onSeePoll,
        onCancel: onCancel,
      ),
    ),
  );
}

/// O conteúdo da ficha. É `ConsumerWidget` porque os nomes dos presentes são uma
/// leitura própria — a lista de participações traz só a contagem.
class _DetailsSheet extends ConsumerWidget {
  const _DetailsSheet({
    required this.clubId,
    required this.activity,
    required this.onEdit,
    required this.onSeePoll,
    required this.onCancel,
  });

  final String clubId;
  final Activity activity;
  final VoidCallback onEdit;
  final VoidCallback onSeePoll;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final participants = ref.watch(activityParticipantsProvider(clubId, activity.id));
    // REQ-067: only an activity with a poll has a result to open
    final hasPoll = ref.watch(activityPollProvider(activity.id)).value != null;

    return SafeArea(
      key: ActivitiesKeys.detailsSheet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        // O que faz a folha acompanhar o conteúdo: sem isto a `Column` ocuparia
        // o teto inteiro, e a folha de duas linhas viria com 85% de tela vazia.
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Cabeçalho fixo ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              0,
              AppSpacing.s16,
              AppSpacing.s12,
            ),
            child: Reveal(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(activity.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.s12),
                  _DetailLine(label: S.activityType, value: activity.typeName),
                  // Data **completa** aqui: a lista mostra `05/08` porque o ano
                  // está no cabeçalho dela, e a ficha se abre sem esse contexto.
                  _DetailLine(label: S.date, value: _dateLabel(activity, Fmt.date)),
                  _DetailLine(label: S.activityPoints, value: S.pointsLabel(activity.points)),
                  // Pergunta ao domínio se há causa; não compara o nome com nulo.
                  if (activity.hasGlobalCause)
                    _DetailLine(
                      label: S.globalCause,
                      value: activity.globalCauseName ?? S.globalCauseNone,
                    ),
                  _DetailLine(
                    label: S.activityStatus,
                    // Também pergunta ao domínio: quem sabe dizer se está
                    // cancelada é `isCanceled`, não um `canceledAt != null` aqui.
                    value: activity.isCanceled ? S.activityStatusCanceled : S.activityStatusActive,
                  ),
                ],
              ),
            ),
          ),
          const HairlineDivider(),
          // ── Miolo rolável ─────────────────────────────────────────────────
          //
          // `Flexible`, não `Expanded`: com pouco conteúdo ele fica do tamanho
          // do conteúdo; com muito, para no que sobrou do teto e rola. Trocar
          // por `Expanded` reintroduziria a folha sempre cheia.
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(S.activityDetailsNote, style: theme.sectionLabel),
                        const SizedBox(height: AppSpacing.s4),
                        Text(
                          key: ActivitiesKeys.detailsNote,
                          // Sem observação, a frase ocupa o lugar do texto: o
                          // campo vazio deixaria a ficha parecendo carregada
                          // pela metade.
                          activity.note ?? S.noNote,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: activity.note == null ? theme.colorScheme.onSurfaceVariant : null,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        // A contagem vem da participação, que já a traz; os
                        // nomes vêm da leitura própria. Assim o título da seção
                        // aparece completo antes de os nomes chegarem, em vez de
                        // pular de '' para '38 participantes'.
                        Text(
                          '${S.activityDetailsParticipants} · '
                          '${S.participantsCount(activity.attendanceCount)}',
                          style: theme.sectionLabel,
                        ),
                      ],
                    ),
                  ),
                  AsyncView(
                    value: participants,
                    onRetry: () => ref.invalidate(
                      activityParticipantsProvider(clubId, activity.id),
                    ),
                    // O esqueleto padrão é de lista de tela cheia e estouraria a
                    // altura que sobrou aqui dentro.
                    loading: const Padding(
                      padding: EdgeInsets.all(AppSpacing.s16),
                      child: Skeleton(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SkeletonBox(width: double.infinity, height: AppSpacing.s16),
                            SizedBox(height: AppSpacing.s12),
                            SkeletonBox(width: double.infinity, height: AppSpacing.s16),
                          ],
                        ),
                      ),
                    ),
                    data: (members) => members.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.s16,
                              AppSpacing.s8,
                              AppSpacing.s16,
                              0,
                            ),
                            child: Text(
                              key: ActivitiesKeys.detailsNoParticipants,
                              S.noParticipantsYet,
                            ),
                          )
                        : Column(
                            key: ActivitiesKeys.detailsParticipants,
                            // Sem isto cada nome fica centralizado na largura da
                            // folha, e a coluna de nomes desalinha da margem que
                            // o cabeçalho e a observação seguem.
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // **Não é `ListTile`.** Ele reserva altura de alvo
                              // de toque (48 px, ou 40 no `dense`) e encolhe a
                              // fonte junto — e aqui nada é tocável: a lista é
                              // de leitura, conferida contra a chamada. Um
                              // `Padding` dá o nome maior em linhas mais
                              // apertadas, e cabem mais nomes por tela.
                              //
                              // Só o nome: um avatar por linha em 360 px
                              // roubaria a largura do nome longo.
                              for (final member in members)
                                Padding(
                                  key: ActivitiesKeys.detailsParticipant(member.id),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.s16,
                                    vertical: AppSpacing.s4,
                                  ),
                                  child: Text(
                                    member.fullName,
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          const HairlineDivider(),
          // REQ-067: the poll answer arrives after the sheet opens, so the button grows in instead of jumping
          AnimatedSize(
            duration: context.duration((motion) => motion.fast),
            alignment: Alignment.topCenter,
            child: hasPoll
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s16,
                      AppSpacing.s16,
                      0,
                    ),
                    child: AppButton(
                      key: ActivitiesKeys.detailsPoll,
                      label: S.seePoll,
                      variant: AppButtonVariant.outline,
                      expand: true,
                      onPressed: () {
                        Navigator.of(context).pop();
                        onSeePoll();
                      },
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          // ── Ações fixas ───────────────────────────────────────────────────
          //
          // Ficam fora do miolo de propósito: com 38 presentes, um botão que
          // rolasse junto ficaria a 38 nomes de distância.
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: IntrinsicHeight(
              // Com o rótulo de cancelar em duas linhas, o botão vizinho
              // acompanha a altura em vez de flutuar no meio. `stretch` sozinho
              // não serve: dentro da Column a altura chega sem limite.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AppButton(
                      key: ActivitiesKeys.detailsEdit,
                      label: S.edit,
                      variant: AppButtonVariant.outline,
                      expand: true,
                      // Fecha antes de agir: as duas ações navegam ou abrem
                      // diálogo atrás da folha.
                      onPressed: () {
                        Navigator.of(context).pop();
                        onEdit();
                      },
                    ),
                  ),
                  // Cancelar só aparece enquanto a participação vale — a mesma
                  // pergunta que o menu da linha já faz ao domínio. Sem ele, o
                  // editar ocupa a largura toda em vez de deixar meia folha vazia.
                  if (activity.canBeCanceled) ...[
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(
                      child: AppButton(
                        key: ActivitiesKeys.detailsCancel,
                        label: S.cancelActivity,
                        variant: AppButtonVariant.danger,
                        expand: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          onCancel();
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma linha 'rótulo: valor' da ficha.
class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: theme.textTheme.labelLarge),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
