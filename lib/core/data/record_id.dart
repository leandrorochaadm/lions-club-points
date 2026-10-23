import 'dart:math';

/// Gera no app o id de um registro do PocketBase, para encadear criações no
/// mesmo batch (clube → acesso → associado → mandato).
///
/// Não serve para `club_invite` e `club_invite_contact`: o id deles tem 6
/// caracteres e vem do `InviteCode`.
abstract final class RecordId {
  static const int length = 15;
  static const String alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';

  /// Id no padrão do PocketBase (`[a-z0-9]{15}`). Sem [random], usa
  /// `Random.secure()`.
  static String generate([Random? random]) {
    final source = random ?? Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(alphabet[source.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }
}
