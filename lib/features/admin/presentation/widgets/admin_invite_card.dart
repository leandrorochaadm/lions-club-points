import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppCard,
        AppIcons,
        AppSheetHeader,
        AppSpacing,
        AppTextField,
        SuccessCheck,
        showAppBottomSheet;

/// O cartão que emite um convite de fundação.
///
/// **Sai da tela com o texto pronto na área de transferência.** O sistema não
/// envia nada: quem manda a mensagem é o administrador, pelo mesmo WhatsApp que
/// já usa. Emitir um convite e deixá-lo na lista para ser copiado depois seria
/// um passo a mais sem ganho — na prática se emite justamente porque se vai
/// mandar agora.
class AdminInviteCard extends ConsumerStatefulWidget {
  const AdminInviteCard({super.key});

  @override
  ConsumerState<AdminInviteCard> createState() => _AdminInviteCardState();
}

class _AdminInviteCardState extends ConsumerState<AdminInviteCard> {
  /// Code of the last invite generated here; drives the success check.
  String? _issuedCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final issuedCode = _issuedCode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: AppCard(
        key: AdminKeys.inviteCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.founderInvitesHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s12,
              runSpacing: AppSpacing.s8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppButton(
                  key: AdminKeys.issueInviteButton,
                  label: S.newFounderInvite,
                  leadingIcon: AppIcons.add.regular,
                  onPressed: () => unawaited(_issue()),
                ),
                if (issuedCode != null) SuccessCheck(key: ValueKey(issuedCode)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _issue() async {
    Result<AdminInvite>? result;
    // The request runs inside the sheet, whose button stays locked until it answers.
    await showAppBottomSheet<void>(
      context,
      builder: (_) => _NoteSheet(
        onSubmit: (note) async {
          result = await ref.read(adminRepositoryProvider).issueFounderInvite(note: note);
          // Antes da cópia, pelo mesmo motivo de `admin_access_section`: o
          // convite existe no banco, e a lista tem de mostrá-lo mesmo que o
          // navegador recuse a área de transferência.
          if (mounted && result is Success<AdminInvite>) ref.invalidate(adminInvitesProvider);
        },
      ),
    );
    if (!mounted) return;

    switch (result) {
      case Success(value: final invite):
        setState(() => _issuedCode = invite.code);
        final message = ref.read(buildFounderInviteMessageProvider)(
          link: Routes.toInvite(AppConfig.publicHost, invite.code),
          // **O prazo que o banco carimbou**, e não `agora + 30 dias` calculado
          // aqui: recalcular produziria uma data que diverge da real assim que
          // os dois relógios discordarem.
          expiresAt: invite.expiresAt,
        );
        await copyToClipboard(context, message, successMessage: S.founderInviteCopied);
      case Failed(:final failure):
        showProblem(context, failure.message);
      case null:
        break;
    }
  }
}

/// Pergunta para quem é o convite.
///
/// A anotação é **obrigatória** — validação de forma, e portanto legítima na
/// tela. Sem ela, trinta convites viram trinta códigos anônimos e o
/// administrador não sabe mais qual foi para quem.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.onSubmit});

  final Future<void> Function(String note) onSubmit;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    _sending = true;
    final navigator = Navigator.of(context);
    await widget.onSubmit(_note.text.trim());
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.s16,
      0,
      AppSpacing.s16,
      AppSpacing.s16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s16,
        children: [
          const AppSheetHeader(title: S.newFounderInvite, showClose: false),
          AppTextField(
            key: AdminKeys.inviteNoteField,
            controller: _note,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: S.founderNoteLabel,
              hintText: S.founderNoteHint,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => unawaited(_submit()),
            validator: (value) => (value ?? '').trim().isEmpty ? S.founderNoteRequired : null,
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              AppButton(
                label: S.cancel,
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.of(context).pop(),
              ),
              AppButton(
                key: AdminKeys.inviteConfirmButton,
                label: S.newFounderInvite,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
