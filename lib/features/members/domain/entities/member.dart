import 'package:freezed_annotation/freezed_annotation.dart';

part 'member.freezed.dart';

/// Associado do clube.
///
/// Nome e sobrenome são obrigatórios. Entrada no meio do ano não tem
/// proporcionalidade: quem entra em março concorre com o que pontuar de março
/// em diante.
@freezed
abstract class Member with _$Member {
  const factory Member({
    required String id,
    required String clubId,
    required String firstName,
    required String lastName,

    /// `false` para quem saiu do clube. A saída **preserva** presenças e
    /// extrato; o retorno reativa com os pontos que já existiam. Por isso é um
    /// estado, nunca uma exclusão.
    @Default(true) bool active,
  }) = _Member;

  const Member._();

  String get fullName => '$firstName $lastName';

  /// Name used to find a repeated one.
  String get comparableName => comparableNameOf(fullName);

  /// Accented letters of Portuguese and, at the same position, the plain ones.
  /// Duplicated on purpose in `comparable_name` (SQL): keep both tables equal.
  static const String accentedLetters = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑáàâãäéèêëíìîïóòôõöúùûüçñ';
  static const String plainLetters = 'AAAAAEEEEIIIIOOOOOUUUUCNaaaaaeeeeiiiiooooouuuucn';

  /// [name] without accents, case or extra spaces.
  static String comparableNameOf(String name) {
    // REQ-011
    final plain = name.split('').map((letter) {
      final index = accentedLetters.indexOf(letter);
      return index < 0 ? letter : plainLetters[index];
    }).join();
    return plain.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Quem saiu do clube fica fora do ranking, mas continua com extrato
  /// acessível pela lista de associados.
  bool get isOutOfDispute => !active;

  /// Divide uma linha colada em nome e sobrenome.
  ///
  /// É regra de domínio, não formatação de tela: 'nome e sobrenome
  /// obrigatórios' é uma exigência do clube, e a mesma divisão precisa valer
  /// tanto na colagem em lote quanto no cadastro avulso. Devolve `null` quando
  /// a linha não tem as duas partes.
  static ({String firstName, String lastName})? splitFullName(String line) {
    final parts = line.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.length < 2) return null;
    return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
  }
}
