import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/utils/pwa_install.dart';

/// Convite para colocar o ícone na tela inicial.
///
/// Faixa discreta, no primeiro acesso pelo celular. **Não volta se for
/// dispensada** — insistir com um usuário leigo é o oposto do que o clube
/// precisa.
///
/// É um dos três lugares em que o brasão do Lions aparece.
class InstallBanner extends StatefulWidget {
  const InstallBanner({super.key});

  @override
  State<InstallBanner> createState() => _InstallBannerState();
}

class _InstallBannerState extends State<InstallBanner> {
  final _install = const PwaInstall();
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    if (_hidden || !_install.isAvailable) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 40),
            const SizedBox(width: AppTheme.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(S.installTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppTheme.space4),
                  Text(S.installHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppTheme.space8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          _install.dismiss();
                          setState(() => _hidden = true);
                        },
                        child: const Text(S.installLater),
                      ),
                      const SizedBox(width: AppTheme.space8),
                      ElevatedButton(
                        onPressed: () async {
                          await _install.prompt();
                          if (mounted) setState(() => _hidden = true);
                        },
                        child: const Text(S.install),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
