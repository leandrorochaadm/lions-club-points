import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppIcons, AppRadius, AppSheetHeader, AppSpacing, showAppBottomSheet;

/// Copia para a área de transferência **e resolve a recusa do navegador**.
///
/// ── Por que isto não pode ser um `Clipboard.setData` solto ──────────────────
///
/// Navegador só deixa escrever na área de transferência sob *transient user
/// activation*: uma janela de poucos segundos aberta por um gesto de verdade.
/// **Um `await` de rede consome essa janela.** Quando a resposta do Supabase
/// chega, o Chrome já não considera a ação iniciada pelo usuário e recusa com
/// `PlatformException(copy_fail)`.
///
/// É o que acontecia ao emitir convite no painel do administrador: o diálogo
/// pedia a anotação, a função do banco criava o convite, e a cópia falhava
/// depois. Pior — a exceção escapava e derrubava o resto do método, inclusive o
/// `ref.invalidate` que atualizaria a lista. **O convite existia no banco e a
/// tela dizia que nada tinha acontecido**, sem mensagem de sucesso nem de erro.
/// É o desfecho mais caro possível: o administrador emite de novo.
///
/// ── Por que uma folha, e não só um aviso ────────────────────────────────────
///
/// O texto perdido é um convite com código que **não se digita de memória** e
/// não aparece em lugar nenhum depois. Um "não foi possível copiar" deixaria o
/// administrador com um convite válido e inalcançável. A folha põe o texto à
/// vista, selecionável, e oferece um botão — cujo toque é gesto fresco, então
/// a segunda tentativa costuma passar.
///
/// Chamar isto **nunca lança**: o objetivo é justamente que uma recusa da área
/// de transferência não interrompa o que vem depois da cópia.
Future<void> copyToClipboard(
  BuildContext context,
  String text, {
  required String successMessage,
}) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showDone(context, successMessage);
  } on Object {
    if (context.mounted) await _showManualCopy(context, text, successMessage);
  }
}

/// O socorro: o texto à vista, com uma segunda tentativa a um toque.
Future<void> _showManualCopy(
  BuildContext context,
  String text,
  String successMessage,
) => showAppBottomSheet<void>(
  context,
  isScrollControlled: true,
  builder: (sheetContext) => KeyedSubtree(
    key: CopyKeys.manualDialog,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSheetHeader(title: S.copyBlockedTitle, showClose: false),
            const Text(S.copyBlockedMessage),
            const SizedBox(height: AppSpacing.s12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: Theme.of(sheetContext).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              // `SelectableText`, e não `Text`: é o que sustenta a promessa da
              // mensagem. Se o botão falhar de novo, selecionar à mão é a última
              // saída — e sem isto não haveria saída nenhuma.
              child: SelectableText(
                key: CopyKeys.manualText,
                text,
                style: Theme.of(sheetContext).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                AppButton(
                  key: CopyKeys.manualClose,
                  label: S.close,
                  variant: AppButtonVariant.text,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
                AppButton(
                  key: CopyKeys.manualCopy,
                  label: S.copyShort,
                  leadingIcon: AppIcons.copy.regular,
                  // Second attempt, with no network in between: the tap just
                  // happened, so the activation window is open. On a new refusal
                  // the sheet stays open with the selectable text.
                  onPressed: () async {
                    try {
                      await Clipboard.setData(ClipboardData(text: text));
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                      if (context.mounted) showDone(context, successMessage);
                    } on Object {
                      if (sheetContext.mounted) showProblem(sheetContext, S.copyStillBlocked);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ),
);
