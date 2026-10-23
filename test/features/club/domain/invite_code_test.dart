import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';

void main() {
  test('gera no formato e só com o alfabeto', () {
    final random = Random(1);
    final format = RegExp('^LIONS-[${InviteCode.alphabet}]{6}\$');
    for (var i = 0; i < 200; i++) {
      expect(InviteCode.generate(random), matches(format));
    }
  });

  test('alfabeto tem 31 símbolos sem ambíguos', () {
    expect(InviteCode.alphabet.length, 31);
    expect(InviteCode.alphabet.split('').toSet().length, 31);
    for (final symbol in ['0', 'O', '1', 'I', 'L']) {
      expect(InviteCode.alphabet.contains(symbol), isFalse);
    }
    expect(InviteCode.length, 6);
  });

  test('mesma semente gera o mesmo código', () {
    expect(InviteCode.generate(Random(42)), InviteCode.generate(Random(42)));
  });

  test('normaliza espaços e caixa', () {
    expect(InviteCode.normalize(' lions-ab23cd '), 'LIONS-AB23CD');
  });

  test('converte código em id de registro', () {
    expect(InviteCode.toRecordId('LIONS-AB23CD'), 'ab23cd');
    expect(InviteCode.toRecordId(' lions-ab23cd '), 'ab23cd');
    expect(InviteCode.toRecordId('AB23CD'), 'ab23cd');
  });

  test('ida e volta entre código e id', () {
    expect(InviteCode.fromRecordId('ab23cd'), 'LIONS-AB23CD');
    final random = Random(7);
    for (var i = 0; i < 50; i++) {
      final code = InviteCode.generate(random);
      expect(InviteCode.fromRecordId(InviteCode.toRecordId(code)), code);
      expect(InviteCode.toRecordId(code), matches(RegExp(r'^[a-z0-9]{6}$')));
    }
  });

  test('prazos e tentativas do convite', () {
    expect(InviteCode.partnerValidity, const Duration(days: 7));
    expect(InviteCode.founderValidity, const Duration(days: 30));
    expect(InviteCode.maxGenerationAttempts, 10);
  });
}
