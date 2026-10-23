import 'dart:math';

/// Código do convite: `LIONS-AB23CD`.
///
/// O alfabeto tira os símbolos ambíguos (`0`/`O`, `1`/`I`/`L` ) porque o código
/// é ditado por telefone e digitado à mão. No PocketBase, o id do registro
/// `club_invite` é só a parte de 6 caracteres, em minúsculas (`ab23cd`).
abstract final class InviteCode {
  static const String prefix = 'LIONS-';

  /// 31 símbolos, sem `0`, `O`, `1`, `I` e `L`.
  static const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const int length = 6;
  static const Duration partnerValidity = Duration(days: 7);
  static const Duration founderValidity = Duration(days: 30);
  static const int maxGenerationAttempts = 10;

  /// Valor do `Duplicate.field` quando o servidor recusa o id do convite por
  /// repetição; o usecase que gerou o código sorteia outro. Não é campo de
  /// formulário: esgotadas as tentativas, a tela recebe `UnexpectedFailure`.
  static const String takenField = 'invite_code';

  /// Sorteia um código novo. Não confere repetição: quem repete é o usecase,
  /// até [maxGenerationAttempts], quando o servidor responde id duplicado.
  static String generate(Random random) {
    final symbols = List.generate(length, (_) => alphabet[random.nextInt(alphabet.length)]);
    return '$prefix${symbols.join()}';
  }

  /// Tira espaços e põe em maiúsculas.
  static String normalize(String raw) => raw.trim().toUpperCase();

  /// Converte o código no id do registro (`LIONS-AB23CD` → `ab23cd`).
  ///
  /// Não valida o formato: código inexistente vira 404 no repository, e os
  /// códigos do demo usam símbolos fora do [alphabet].
  static String toRecordId(String code) {
    final normalized = normalize(code);
    final bare = normalized.startsWith(prefix) ? normalized.substring(prefix.length) : normalized;
    return bare.toLowerCase();
  }

  /// Caminho inverso de [toRecordId] (`ab23cd` → `LIONS-AB23CD`).
  static String fromRecordId(String id) => '$prefix${id.toUpperCase()}';
}
