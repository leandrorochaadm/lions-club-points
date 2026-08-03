import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';

/// Cabeçalho de grupo dentro de uma lista — 'FORA DA DISPUTA'.
///
/// O exemplo era 'ATIVIDADES', da tabela de pontos: ela tinha dois grupos, e os
/// dois saíram com o catálogo único. Quem sobrou é a lista de associados.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppTheme.screenPadding,
      AppTheme.space24,
      AppTheme.screenPadding,
      AppTheme.space8,
    ),
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// Nota de rodapé de uma tela — o texto de apoio que explica uma regra.
class Footnote extends StatelessWidget {
  const Footnote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppTheme.screenPadding),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

/// Faixa informativa discreta abaixo do título — o selo de ano encerrado.
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space8,
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

/// Diálogo de confirmação de duas etapas.
///
/// Usado onde o segundo toque é requisito: cancelar participação (mostrando
/// quantos perdem pontos), conceder acesso (mostrando que o associado sai do
/// ranking) e encerrar o ano.
///
/// Devolve `true` apenas quando o usuário confirma.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final theme = Theme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(S.back),
        ),
        ElevatedButton(
          style: destructive
              ? ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Aviso curto de conclusão. Frase seca, sem exclamação e sem emoji:
/// 'Presença salva.', não 'Parabéns! Você marcou a presença!'.
void showDone(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}
