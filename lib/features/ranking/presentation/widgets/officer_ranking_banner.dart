import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/officer_ranking_notice.dart';

/// Avisa o dirigente, dentro do próprio ranking, por que ele não está na lista.
///
/// **A explicação existia só na mensagem do WhatsApp**, lida uma vez e meses
/// antes. Quem abre o ranking em outubro e não se acha nele não tem onde
/// procurar o motivo — e a leitura natural é que o sistema errou, ou que alguém
/// o apagou da lista.
///
/// Uma linha, porque a tela de referência tem 360 px e o ranking é o que a
/// pessoa veio ver: o texto inteiro moraria mal ali, todo dia, para uma
/// informação que se lê uma vez. Tocando, o diálogo traz a explicação completa —
/// a mesma dos convites, vinda de [OfficerRankingNotice].
///
/// **A faixa não substitui o aviso do primeiro acesso, e vice-versa.** Aquele
/// resolve a entrada (a pessoa precisa saber antes de começar); esta resolve a
/// recorrência (a dúvida volta em outubro, quando ninguém lembra de um diálogo
/// visto uma vez). Ver [showOfficerNotice].
class OfficerRankingBanner extends StatelessWidget {
  const OfficerRankingBanner({required this.role, super.key});

  final ClubRole role;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: InkWell(
        key: RankingKeys.officerBanner,
        onTap: () => showOfficerNotice(context, role: role),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.screenPadding,
            vertical: AppTheme.space8,
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(S.officerNotRanked, style: theme.textTheme.bodySmall),
              ),
              Text(
                S.officerNotRankedAction,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A explicação inteira, em diálogo.
///
/// Dois usos, e a diferença entre eles é [mustAcknowledge]:
///
/// - **primeiro acesso** (`true`): não fecha por toque fora nem pelo botão do
///   aparelho, e sai só pelo "Entendi". É a única vez em que o sistema
///   interrompe a pessoa com isto, e interromper sem exigir leitura seria
///   gastar a interrupção à toa;
/// - **consulta pela faixa** (`false`): quem abriu já sabe o que vai ler e pode
///   fechar como quiser.
Future<void> showOfficerNotice(
  BuildContext context, {
  required ClubRole role,
  bool mustAcknowledge = false,
}) => showDialog<void>(
  context: context,
  barrierDismissible: !mustAcknowledge,
  builder: (context) => PopScope(
    canPop: !mustAcknowledge,
    child: AlertDialog(
      key: RankingKeys.officerDialog,
      title: const Text(S.officerNotRankedTitle),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final paragraph in OfficerRankingNotice.paragraphsForCurrentOfficer(role)) ...[
              Text(paragraph, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppTheme.space12),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: RankingKeys.officerDialogClose,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(mustAcknowledge ? S.understood : S.close),
        ),
      ],
    ),
  ),
);
