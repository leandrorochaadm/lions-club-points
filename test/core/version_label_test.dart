import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/ui/version_label.dart';

/// O rótulo de versão da tela de entrada — o que responde "o que está no ar?".
void main() {
  group('o texto mostra só o que existe', () {
    test('com o commit, versão e hash, nessa ordem', () {
      expect(
        versionLabelText(version: '1.0.0+7', sha: '040f8de'),
        'versão 1.0.0+7 (040f8de)',
      );
    });

    test('sem o commit, nada de parêntese vazio', () {
      final texto = versionLabelText(version: '1.0.0+7');

      expect(texto, 'versão 1.0.0+7');
      expect(texto, isNot(contains('(')));
    });

    // O `+N` sobe a cada push, pelo `tool/hooks/pre-push`. É ele que ordena
    // duas publicações; a data sairia do rótulo justamente por ser a terceira
    // forma de dizer isso.
    test('o número do build acompanha a versão, sem separador extra', () {
      expect(versionLabelText(version: '1.2.0+31'), 'versão 1.2.0+31');
    });
  });

  group('memberVersionText', () {
    // REQ-089 C1: João, app on version 1.2.0, build 45, last change 81232bc, taps Perfil: sees
    // "Versão 1.2.0 (45) · 81232bc", 1 "Meu acesso" item and 1 "Sair" button
    test('should show version, build and change code', () {
      expect(memberVersionText(version: '1.2.0+45', sha: '81232bc'), 'Versão 1.2.0 (45) · 81232bc');
    });

    // REQ-089: outside the publishing build there is no change code
    test('should drop the change code when there is none', () {
      final text = memberVersionText(version: '1.2.0+45');

      expect(text, 'Versão 1.2.0 (45)');
      expect(text, isNot(contains('·')));
    });

    // REQ-089: without a build number there are no parentheses
    test('should drop the build number when there is none', () {
      expect(memberVersionText(version: '1.2.0'), 'Versão 1.2.0');
      expect(memberVersionText(version: '1.2.0', sha: '81232bc'), 'Versão 1.2.0 · 81232bc');
      expect(memberVersionText(version: '1.2.0+'), 'Versão 1.2.0');
    });
  });

  // O `--dart-define=APP_VERSION` do workflow `Publicar` só vale no build de
  // publicação. Fora dele quem responde é o `defaultValue`, escrito à mão — e
  // versão escrita duas vezes desencontra em silêncio: o build local passaria
  // a mentir no dia em que o `pubspec.yaml` subisse para 1.1.0.
  test('o padrão de AppConfig.appVersion acompanha o pubspec', () {
    final manifesto = File('pubspec.yaml').readAsStringSync();
    final versao = RegExp(
      r'^version:\s*(.+)$',
      multiLine: true,
    ).firstMatch(manifesto)?.group(1)?.trim();

    expect(versao, isNotNull, reason: 'o pubspec.yaml precisa ter `version:`');
    expect(
      AppConfig.appVersion,
      versao,
      reason:
          'o `defaultValue` de AppConfig.appVersion ficou para trás do '
          'pubspec.yaml — atualize os dois juntos',
    );
  });
}
