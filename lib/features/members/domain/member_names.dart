import 'package:lions_club_points/features/members/domain/entities/member.dart';

typedef MemberName = ({String firstName, String lastName});

/// Regras do nome do associado: obrigatório e único no clube.
///
/// Era o `check` e o `unique (club_id, first_name, last_name)` do banco. Agora
/// vale só no app, e quem chamar a API direto burla só no próprio clube
/// (decisão do plano-mestre da migração).
abstract final class MemberNames {
  /// Chave de campo das falhas.
  static const String field = 'name';

  /// Nome e sobrenome sem espaços nas pontas; `null` se algum ficar vazio.
  static MemberName? clean(String firstName, String lastName) {
    final first = firstName.trim();
    final last = lastName.trim();
    if (first.isEmpty || last.isEmpty) return null;
    return (firstName: first, lastName: last);
  }

  /// `true` se algum associado, ativo ou não, já tem exatamente este nome.
  static bool isTaken(Iterable<Member> members, MemberName name, {String? exceptId}) => members.any(
    (member) => member.id != exceptId && member.firstName == name.firstName && member.lastName == name.lastName,
  );

  /// Os nomes que ainda não existem, aparados e na ordem recebida, sem
  /// repetir o mesmo nome dentro da própria lista.
  static List<MemberName> notTaken(Iterable<Member> members, List<MemberName> names) {
    final result = <MemberName>[];
    for (final raw in names) {
      final name = clean(raw.firstName, raw.lastName);
      if (name == null) continue;
      if (isTaken(members, name) || result.contains(name)) continue;
      result.add(name);
    }
    return result;
  }
}
