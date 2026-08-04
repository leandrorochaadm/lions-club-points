import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// Mostra o convite do outro dirigente e a mensagem pronta para o WhatsApp.
///
/// **O sistema não envia nada.** Quem convida é o fundador, pelo mesmo WhatsApp
/// que ele já usa — e sem esta parada ele terminaria o cadastro sem saber que
/// existe um convite a mandar.
///
/// **Nenhuma credencial aparece aqui**, e é a diferença para o diálogo que este
/// substituiu no cadastro: quem aceita o convite escolhe a própria senha. O que
/// se copia é um link, não um usuário e uma senha.
Future<void> showInviteCreatedDialog(
  BuildContext context,
  WidgetRef ref, {
  required PartnerInvite invite,
  required String clubName,
}) {
  final link = Routes.toInvite(AppConfig.publicHost, invite.code);
  final message = ref.read(buildInviteMessageProvider)(
    role: invite.role,
    clubName: clubName,
    link: link,
    expiresAt: invite.expiresAt,
  );

  return showDialog<void>(
    context: context,
    // Sair sem ler deixaria o fundador sem saber o que fazer com o convite que
    // acabou de nascer.
    barrierDismissible: false,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(S.inviteCreatedTitle(invite.role.label.toLowerCase())),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.inviteChooseRole, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppTheme.space16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.space12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                ),
                // O link inteiro, e não só o código: é ele que vai para o
                // WhatsApp, e montá-lo à mão é onde se erra.
                child: Text(link, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(height: AppTheme.space12),
              // Logo abaixo do link e antes do botão: é aqui que o fundador
              // decide entre copiar este e encaminhar o convite dele, que
              // acabou de usar e ainda está no WhatsApp.
              Text(
                S.inviteIsPersonal,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.all(AppTheme.space12),
        actions: [
          TextButton(
            key: InviteCreatedDialogKeys.laterButton,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(S.inviteCreatedLater),
          ),
          ElevatedButton.icon(
            key: InviteCreatedDialogKeys.copyButton,
            // Sem `copyToClipboard`, pelo mesmo motivo de
            // `access_created_dialog`: o link já está impresso acima. O
            // `catch` existe para a recusa não levar junto o `pop`.
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: message));
                if (context.mounted) {
                  showDone(context, S.inviteCopied);
                  Navigator.of(context).pop();
                }
              } on Object {
                if (context.mounted) showDone(context, S.copyStillBlocked);
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text(S.copyInvite),
          ),
        ],
      );
    },
  );
}
