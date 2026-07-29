import 'dart:math';

import 'package:lions_club_points/features/club/domain/slug_generator.dart';

/// Gera o nome de usuário com que uma pessoa entra no sistema: `carlos.k4p2`.
///
/// Três exigências, e a terceira é a que costuma ser esquecida:
///
/// - **único entre todos os clubes**, porque o nome de usuário vira endereço
///   no provedor de login, e "carlos" existe em muitos clubes;
/// - **fácil de ditar por telefone e digitar no celular** — quem recebe é um
///   associado leigo, muitas vezes de idade avançada;
/// - **não derivável do que é público.** O sufixo **não** pode ser o do slug do
///   clube: o nome do associado aparece no ranking aberto e o slug está na URL
///   divulgada no WhatsApp. Com a senha inicial igual ao usuário, qualquer
///   pessoa com o link montaria a credencial e entraria antes do secretário —
///   e, como a troca de senha é obrigatória no primeiro acesso, trancaria o
///   dono para fora.
class UsernameGenerator {
  /// [random] é injetável para o teste verificar o formato sem depender de
  /// sorte.
  UsernameGenerator({Random? random}) : _random = random ?? Random.secure();

  /// Sem vogais nem caracteres ambíguos (`0`/`o`, `1`/`l`): o usuário é ditado
  /// por telefone.
  static const String _alphabet = '23456789bcdfghjkmnpqrstvwxz';

  static const int _suffixLength = 4;

  final Random _random;

  /// Nome de usuário a partir do nome completo do associado.
  ///
  /// Usa só o primeiro nome: `carlos.k4p2` é mais curto de digitar que
  /// `carlos.souza.k4p2`, e a unicidade vem do sufixo, não do sobrenome.
  String call(String fullName) {
    final first = SlugGenerator.slugify(fullName).split('-').first;
    final base = first.isEmpty ? 'usuario' : first;
    return '$base.${_suffix()}';
  }

  String _suffix() => List.generate(
    _suffixLength,
    (_) => _alphabet[_random.nextInt(_alphabet.length)],
  ).join();
}
