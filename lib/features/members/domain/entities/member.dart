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
    final parts = line
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length < 2) return null;
    return (firstName: parts.first, lastName: parts.sublist(1).join(' '));
  }
}
