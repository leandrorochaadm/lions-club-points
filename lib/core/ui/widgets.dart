import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppAsyncCallback, AppBanner, AppFeedbackType, AppSpacing, Reveal, showAppConfirmDialog, showAppToast;

/// Cabeçalho de grupo dentro de uma lista — 'FORA DA DISPUTA'.
///
/// O exemplo era 'ATIVIDADES', da tabela de pontos: ela tinha dois grupos, e os
/// dois saíram com o catálogo único. Quem sobrou é a lista de associados.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Reveal(
    id: 'section-$label',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s24, AppSpacing.s16, AppSpacing.s8),
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

/// Nota de rodapé de uma tela — o texto de apoio que explica uma regra.
class Footnote extends StatelessWidget {
  const Footnote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.s16),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

/// Faixa informativa discreta abaixo do título — o selo de ano encerrado.
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: AppBanner(message: text, type: AppFeedbackType.info),
  );
}

/// Diálogo de confirmação de duas etapas.
///
/// Usado onde o segundo toque é requisito: cancelar participação (mostrando
/// quantos perdem pontos), conceder acesso (mostrando que o associado sai do
/// ranking) e encerrar o ano.
///
/// Devolve `true` apenas quando o usuário confirma.
/// Com [onConfirm], a ação roda dentro do diálogo, que mostra o carregando e o erro e só fecha no sucesso.
/// With [holdLabel] the button shows it and confirms only when held; screen readers read [confirmLabel].
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? holdLabel,
  bool destructive = false,
  AppAsyncCallback? onConfirm,
  String? doneLabel,
}) => showAppConfirmDialog(
  context,
  title: title,
  message: message,
  confirmLabel: confirmLabel,
  holdLabel: holdLabel,
  cancelLabel: S.back,
  destructive: destructive,
  onConfirm: onConfirm,
  doneLabel: doneLabel,
);

/// Aviso curto de conclusão. Frase seca, sem exclamação e sem emoji:
/// 'Presença salva.', não 'Parabéns! Você marcou a presença!'.
void showDone(BuildContext context, String message) => showAppToast(context, message, type: AppFeedbackType.success);

/// Aviso curto de falha, com a frase da própria falha (`failure.message`).
void showProblem(BuildContext context, String message) => showAppToast(context, message, type: AppFeedbackType.error);
