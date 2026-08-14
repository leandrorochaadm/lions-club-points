import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/utils/pwa_install.dart';

/// Convite para colocar o ícone na tela inicial.
///
/// Faixa discreta, no primeiro acesso pelo celular. **Não volta se for
/// dispensada** — insistir com um usuário leigo é o oposto do que o clube
/// precisa.
///
/// É um dos três lugares em que o brasão do Lions aparece.
class InstallBanner extends ConsumerStatefulWidget {
  const InstallBanner({this.install = const PwaInstall(), super.key});

  /// Convite do navegador. O padrão é o de verdade; o parâmetro existe para o
  /// teste poder entrar aqui.
  ///
  /// Fora da web, `PwaInstall` é o stub, e `isAvailable` é sempre falso — o que
  /// tornava esta faixa inteira inalcançável em teste, que roda na VM. Não é
  /// injeção pelo grafo do Riverpod porque não há dependência a resolver: é uma
  /// peça sem estado, e um provider só para ela acrescentaria mais arquivo que
  /// informação.
  final PwaInstall install;

  @override
  ConsumerState<InstallBanner> createState() => _InstallBannerState();
}

class _InstallBannerState extends ConsumerState<InstallBanner> {
  bool _hidden = false;

  /// `true` depois do `install_offered`: a faixa é oferecida uma vez por tela
  /// viva, e o `build` roda a cada quadro.
  bool _offerReported = false;

  PwaInstall get _install => widget.install;

  @override
  Widget build(BuildContext context) {
    if (_hidden || !_install.isAvailable) return const SizedBox.shrink();

    if (!_offerReported) {
      _offerReported = true;
      // Fora do quadro: emitir de dentro do `build` é o que faz uma métrica
      // contar reconstrução em vez de acontecimento.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(telemetryProvider).track(AppEvent.installOffered);
      });
    }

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
                  // `Wrap`, e não `Row`: os dois botões, com a tipografia do
                  // tema, não cabem lado a lado na largura de referência de
                  // 360 px — sobra para o brasão e para o recuo, e a linha
                  // estoura. No `Wrap` eles empilham quando não cabem, e voltam
                  // a ficar lado a lado em tela larga.
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppTheme.space8,
                    runSpacing: AppTheme.space8,
                    children: [
                      TextButton(
                        key: InstallBannerKeys.later,
                        onPressed: () {
                          _install.dismiss();
                          ref.read(telemetryProvider).track(AppEvent.installDismissed);
                          setState(() => _hidden = true);
                        },
                        child: const Text(S.installLater),
                      ),
                      ElevatedButton(
                        key: InstallBannerKeys.install,
                        // O tema dá aos botões `minimumSize: Size.fromHeight`,
                        // que é **largura infinita** — o certo para o botão
                        // principal de um formulário, que ocupa a tela toda.
                        // Numa linha de ações não serve: em `Row` ou `Wrap` o
                        // filho recebe largura ilimitada no eixo principal, e
                        // largura mínima infinita ali é erro de layout.
                        //
                        // A altura mínima continua sendo a do alvo de toque.
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, AppTheme.minTouchTarget),
                        ),
                        onPressed: () async {
                          await _install.prompt();
                          if (!mounted) return;
                          ref.read(telemetryProvider).track(AppEvent.installAccepted);
                          setState(() => _hidden = true);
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
