import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/officer_ranking_notice.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppBanner,
        AppButton,
        AppButtonVariant,
        AppFeedbackType,
        AppSheetHeader,
        AppSpacing,
        PressScale,
        ThemeContext,
        showAppBottomSheet;

/// Avisa o dirigente, dentro do próprio ranking, por que ele não está na lista.
///
/// **A explicação existia só na mensagem do WhatsApp**, lida uma vez e meses
/// antes. Quem abre o ranking em outubro e não se acha nele não tem onde
/// procurar o motivo — e a leitura natural é que o sistema errou, ou que alguém
/// o apagou da lista.
///
/// Uma faixa curta, porque a tela de referência tem 360 px e o ranking é o que
/// a pessoa veio ver: o texto inteiro moraria mal ali, todo dia, para uma
/// informação que se lê uma vez. Tocando, a folha traz a explicação completa —
/// a mesma dos convites, vinda de [OfficerRankingNotice].
///
/// **A faixa não substitui o aviso do primeiro acesso, e vice-versa.** Aquele
/// resolve a entrada (a pessoa precisa saber antes de começar); esta resolve a
/// recorrência (a dúvida volta em outubro, quando ninguém lembra de um aviso
/// visto uma vez). Ver [showOfficerNotice].
class OfficerRankingBanner extends StatelessWidget {
  const OfficerRankingBanner({required this.role, super.key});

  final ClubRole role;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      key: RankingKeys.officerBanner,
      onTap: () => showOfficerNotice(context, role: role),
      child: AppBanner(
        message: S.officerNotRanked,
        type: AppFeedbackType.info,
        actionLabel: S.officerNotRankedAction,
        onAction: () => showOfficerNotice(context, role: role),
      ),
    );
  }
}

/// A explicação inteira, numa folha que sobe de baixo.
///
/// Dois usos, e a diferença entre eles é [mustAcknowledge]:
///
/// - **primeiro acesso** (`true`): não fecha por toque fora, arraste nem pelo
///   botão do aparelho, e sai só pelo "Entendi". É a única vez em que o sistema
///   interrompe a pessoa com isto, e interromper sem exigir leitura seria
///   gastar a interrupção à toa;
/// - **consulta pela faixa** (`false`): quem abriu já sabe o que vai ler e pode
///   fechar como quiser.
Future<void> showOfficerNotice(
  BuildContext context, {
  required ClubRole role,
  bool mustAcknowledge = false,
}) {
  Widget sheet(BuildContext context) => _OfficerNoticeSheet(role: role, mustAcknowledge: mustAcknowledge);
  if (!mustAcknowledge) return showAppBottomSheet<void>(context, builder: sheet);

  // showAppBottomSheet cannot turn the drag off, and a drag closes the sheet
  // even under PopScope, so the mandatory notice opens the sheet itself.
  final motion = context.motion;
  final openSheet = showModalBottomSheet<void>; // ui-lint: ignore UI028 showAppBottomSheet cannot turn the drag off
  return openSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: context.duration((m) => m.slow),
      reverseDuration: context.duration((m) => m.medium),
      curve: motion.sheet,
      reverseCurve: motion.exitCurve,
    ),
    builder: sheet,
  );
}

class _OfficerNoticeSheet extends StatelessWidget {
  const _OfficerNoticeSheet({required this.role, required this.mustAcknowledge});

  final ClubRole role;
  final bool mustAcknowledge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !mustAcknowledge,
      child: KeyedSubtree(
        key: RankingKeys.officerDialog,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSheetHeader(title: S.officerNotRankedTitle, showClose: !mustAcknowledge),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s12,
                    children: [
                      for (final paragraph in OfficerRankingNotice.paragraphsForCurrentOfficer(role))
                        Text(paragraph, style: theme.textTheme.bodyMedium),
                      AppButton(
                        key: RankingKeys.officerDialogClose,
                        label: mustAcknowledge ? S.understood : S.close,
                        variant: AppButtonVariant.primary,
                        expand: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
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
