import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// Mostra o acesso recém-criado e a mensagem pronta para o WhatsApp.
///
/// **O sistema não envia nada.** Quem avisa a pessoa é o presidente, pelo
/// mesmo WhatsApp que ele já usa — e sem esta tela ele sairia do cadastro sem
/// saber que o secretário já tem acesso, nem com que dados.
///
/// A credencial aparece em texto grande porque ela também é ditada por
/// telefone, e some depois: a senha inicial vale só até o primeiro acesso.
Future<void> showAccessCreatedDialog(
  BuildContext context,
  WidgetRef ref, {
  required String memberName,
  required String clubName,
  required String login,
}) {
  final message = ref.read(buildAccessMessageProvider)(
    memberName: memberName,
    clubName: clubName,
    link: AppConfig.publicHost,
    login: login,
  );

  return showDialog<void>(
    context: context,
    // Sair sem ler deixaria o presidente sem saber o que fazer com o acesso
    // que acabou de criar.
    barrierDismissible: false,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(S.accessCreatedTitle(memberName.split(' ').first)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.accessCreatedHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppTheme.space16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.space12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // "WhatsApp", e não "usuário": é como a tela de entrada
                    // chama o campo, e o secretário vai procurar por esse nome.
                    Text(S.whatsApp, style: theme.textTheme.bodySmall),
                    Text(login, style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppTheme.space8),
                    Text(S.password, style: theme.textTheme.bodySmall),
                    Text(login, style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.space12),
              Text(S.accessCreatedFootnote, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.all(AppTheme.space12),
        actions: [
          TextButton(
            key: AccessCreatedDialogKeys.laterButton,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(S.accessCreatedLater),
          ),
          ElevatedButton.icon(
            key: AccessCreatedDialogKeys.copyButton,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: message));
              if (context.mounted) {
                showDone(context, S.accessMessageCopied);
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text(S.copyAccessMessage),
          ),
        ],
      );
    },
  );
}
