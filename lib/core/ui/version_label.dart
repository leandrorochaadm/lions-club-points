import 'package:flutter/material.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/strings.dart';

/// Monta o rótulo de versão com as partes que existirem.
///
/// Função separada do widget porque `sha` vem de `String.fromEnvironment`:
/// dentro do teste ela é sempre vazia, e a condição abaixo nunca seria
/// exercida por um teste de widget. Aqui o valor entra por parâmetro, e o
/// formato passa a ter teste de verdade.
///
/// Fora do build de publicação sobra `versão 1.0.0+1` — sem parêntese vazio.
String versionLabelText({required String version, String sha = ''}) {
  final texto = '${S.versionPrefix} $version';
  return sha.isEmpty ? texto : '$texto ($sha)';
}

const String _buildSeparator = '+';
const String _shaSeparator = ' · ';

/// Version line of the member profile: `Versão 1.2.0 (45) · 81232bc`, each part only when it exists.
// REQ-089
String memberVersionText({required String version, String sha = ''}) {
  final split = version.indexOf(_buildSeparator);
  final number = split < 0 ? version : version.substring(0, split);
  final build = split < 0 ? '' : version.substring(split + _buildSeparator.length);
  return [
    '${S.memberVersionPrefix} $number',
    if (build.isNotEmpty) ' ($build)',
    if (sha.isNotEmpty) '$_shaSeparator$sha',
  ].join();
}

/// Rótulo discreto com a versão publicada — `versão 1.0.0+7 (040f8de)`.
///
/// Existe para responder "o que está no ar agora?" sem abrir o GitHub. É a
/// pergunta que aparece quando alguém do clube relata um problema já
/// corrigido: a resposta depende de saber qual build a pessoa está usando.
class VersionLabel extends StatelessWidget {
  const VersionLabel({super.key});

  /// O rótulo desta compilação.
  static String get text => versionLabelText(
    version: AppConfig.appVersion,
    sha: AppConfig.commitSha,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // `SelectableText` porque o hash acaba sendo lido por WhatsApp quando
    // alguém relata um problema — ditar `040f8de` em voz alta é pior do que
    // tocar e copiar.
    return SelectableText(
      text,
      textAlign: TextAlign.center,
      // Informação de diagnóstico não compete com os campos do formulário.
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Version line of both profiles (member and board): `Versão 1.2.0 (45) · 81232bc`, selectable for the support.
// REQ-089, REQ-106
class ProfileVersionText extends StatelessWidget {
  const ProfileVersionText({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SelectableText(
      memberVersionText(version: AppConfig.appVersion, sha: AppConfig.commitSha),
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}
