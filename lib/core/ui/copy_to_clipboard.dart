import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';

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
/// ── Por que um diálogo, e não só um aviso ───────────────────────────────────
///
/// O texto perdido é um convite com código que **não se digita de memória** e
/// não aparece em lugar nenhum depois. Um "não foi possível copiar" deixaria o
/// administrador com um convite válido e inalcançável. O diálogo põe o texto à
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
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    key: CopyKeys.manualDialog,
    title: const Text(S.copyBlockedTitle),
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(S.copyBlockedMessage),
          const SizedBox(height: AppTheme.space12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.space12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            ),
            // `SelectableText`, e não `Text`: é o que sustenta a promessa da
            // mensagem. Se o botão falhar de novo, selecionar à mão é a última
            // saída — e sem isto não haveria saída nenhuma.
            child: SelectableText(
              key: CopyKeys.manualText,
              text,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    ),
    actionsPadding: const EdgeInsets.all(AppTheme.space12),
    actions: [
      TextButton(
        key: CopyKeys.manualClose,
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(S.close),
      ),
      ElevatedButton.icon(
        key: CopyKeys.manualCopy,
        // Segunda tentativa, agora **sem rede no meio**: o toque acabou de
        // acontecer, então a janela de ativação está aberta. Falhando de novo,
        // o diálogo continua aberto com o texto selecionável — não se empilha
        // outro diálogo por cima.
        onPressed: () async {
          try {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) {
              Navigator.of(context).pop();
              showDone(context, successMessage);
            }
          } on Object {
            if (context.mounted) showDone(context, S.copyStillBlocked);
          }
        },
        icon: const Icon(Icons.copy),
        label: const Text(S.copyShort),
      ),
    ],
  ),
);
