import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AnimatedCount, AppIconView, AppIcons, AppSpacing, HairlineDivider, Reveal, ThemeContext;

/// Encerrar o ano leonístico.
///
/// O ranking vira resultado oficial e a escrita trava. Reabrir depois é poder
/// do administrador da plataforma — e a tela diz isso antes de encerrar, não
/// depois.
class CloseYearPage extends ConsumerStatefulWidget {
  const CloseYearPage({super.key});

  @override
  ConsumerState<CloseYearPage> createState() => _CloseYearPageState();
}

class _CloseYearPageState extends ConsumerState<CloseYearPage> {
  AsyncValue<void> _submitting = const AsyncData(null);

  /// Runs while the confirmation dialog is open. The result only reaches the
  /// [SubmitBar] after the dialog is gone, so that `onSuccess` pops this page and
  /// not the dialog.
  Future<AsyncValue<void>> _close(String clubId) async {
    final year = ref.read(currentLionsYearProvider);

    setState(() => _submitting = const AsyncLoading());
    final state = await AsyncValue.guard(() async {
      await ref.read(closeYearProvider)(clubId, year).unwrap();
      ref
        ..invalidate(yearStatusProvider)
        ..invalidate(clubRankingProvider);
    });
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted && !state.hasError) ref.read(telemetryProvider).track(AppEvent.yearClosed);
    return state;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = ref.watch(currentClubProvider);
    final year = ref.watch(currentLionsYearProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final ranking = ref.watch(clubRankingProvider(club.id, year));

        return AppScaffold(
          title: S.closeYearTitle(year.label),
          body: AsyncView(
            value: ranking,
            onRetry: () => ref.invalidate(clubRankingProvider(club.id, year)),
            data: (ranking) => ListView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              children: [
                Reveal(
                  id: 'close-year-top',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(S.topMemberTitle, style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.s8),
                      _TopMember(ranking: ranking),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                const HairlineDivider(),
                const SizedBox(height: AppSpacing.s16),
                Reveal(
                  id: 'close-year-warning',
                  delay: context.motion.staggerInterval,
                  child: Text(S.closeYearWarning, style: theme.textTheme.bodyMedium),
                ),
                if (ranking.status.isClosed) ...[
                  const SizedBox(height: AppSpacing.s16),
                  const Reveal(id: 'close-year-closed', child: InfoBanner(S.yearClosedShort)),
                ],
              ],
            ),
          ),
          bottomBar: SubmitBar(
            key: CloseYearKeys.submitBar,
            label: S.closeYear,
            state: _submitting,
            destructive: true,
            enabled: !(ranking.value?.status.isClosed ?? true),
            onSubmit: () async {
              // O segundo toque é obrigatório: encerrar é irreversível para o
              // clube.
              AsyncValue<void>? result;
              final confirmed = await confirmAction(
                context,
                title: S.closeYearTitle(year.label),
                message: S.closeYearWarning,
                confirmLabel: S.closeYear,
                destructive: true,
                onConfirm: () async => result = await _close(club.id),
              );
              // Recusar a confirmação não é envio: devolve o botão ao usuário.
              if (!confirmed) return false;
              if (mounted) setState(() => _submitting = result!);
              return true;
            },
            onSuccess: () {
              showDone(context, S.yearClosedDone);
              Navigator.of(context).maybePop();
            },
          ),
        );
      },
    );
  }
}

/// Quem termina o ano com mais pontos.
///
/// Pode haver empate na liderança — nesse caso a tela mostra os dois, em vez de
/// escolher um por conta própria.
class _TopMember extends StatelessWidget {
  const _TopMember({required this.ranking});

  final Ranking ranking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leaders = ranking.leaders;

    if (leaders.isEmpty || leaders.first.points == 0) {
      return Text(
        'Ninguém pontuou neste ano.',
        style: theme.textTheme.bodyMedium,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final leader in leaders) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconView(AppIcons.trophy, active: true, color: context.colors.secondary),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(leader.fullName, style: theme.textTheme.titleLarge),
                    AnimatedCount(
                      value: leader.points,
                      format: (points) =>
                          '${S.pointsLabel(points.round())} · ${S.participations(leader.participations)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
        ],
      ],
    );
  }
}
