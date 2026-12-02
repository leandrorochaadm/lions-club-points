import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';

/// O cartão que emite um convite de fundação.
///
/// **Sai da tela com o texto pronto na área de transferência.** O sistema não
/// envia nada: quem manda a mensagem é o administrador, pelo mesmo WhatsApp que
/// já usa. Emitir um convite e deixá-lo na lista para ser copiado depois seria
/// um passo a mais sem ganho — na prática se emite justamente porque se vai
/// mandar agora.
class AdminInviteCard extends ConsumerWidget {
  const AdminInviteCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      key: AdminKeys.inviteCard,
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.founderInvitesHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppTheme.space12),
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                key: AdminKeys.issueInviteButton,
                onPressed: () => _issue(context, ref),
                icon: const Icon(Icons.add),
                label: const Text(S.newFounderInvite),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _issue(BuildContext context, WidgetRef ref) async {
    final note = await _askNote(context);
    if (note == null || !context.mounted) return;

    final result = await ref.read(adminRepositoryProvider).issueFounderInvite(note: note);
    if (!context.mounted) return;

    switch (result) {
      case Success(value: final invite):
        final message = ref.read(buildFounderInviteMessageProvider)(
          link: Routes.toInvite(AppConfig.publicHost, invite.code),
          // **O prazo que o banco carimbou**, e não `agora + 30 dias` calculado
          // aqui: recalcular produziria uma data que diverge da real assim que
          // os dois relógios discordarem.
          expiresAt: invite.expiresAt,
        );
        // Antes da cópia, pelo mesmo motivo de `admin_access_section`: o
        // convite existe no banco, e a lista tem de mostrá-lo mesmo que o
        // navegador recuse a área de transferência.
        ref.invalidate(adminInvitesProvider);
        await copyToClipboard(context, message, successMessage: S.founderInviteCopied);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }
}

/// Pergunta para quem é o convite.
///
/// A anotação é **obrigatória** — validação de forma, e portanto legítima na
/// tela. Sem ela, trinta convites viram trinta códigos anônimos e o
/// administrador não sabe mais qual foi para quem.
Future<String?> _askNote(BuildContext context) => showDialog<String>(
  context: context,
  builder: (context) => const _NoteDialog(),
);

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_note.text.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(S.newFounderInvite),
    content: Form(
      key: _formKey,
      child: TextFormField(
        key: AdminKeys.inviteNoteField,
        controller: _note,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: S.founderNoteLabel,
          hintText: S.founderNoteHint,
        ),
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submit(),
        validator: (value) => (value ?? '').trim().isEmpty ? S.founderNoteRequired : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(S.cancel),
      ),
      ElevatedButton(
        key: AdminKeys.inviteConfirmButton,
        onPressed: _submit,
        child: const Text(S.newFounderInvite),
      ),
    ],
  );
}
