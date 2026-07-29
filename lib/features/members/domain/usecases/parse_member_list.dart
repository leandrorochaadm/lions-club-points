import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Resultado da leitura da lista colada.
class ParsedMemberList {
  const ParsedMemberList({required this.names, required this.rejected});

  /// Nomes aceitos, na ordem em que foram colados.
  final List<({String firstName, String lastName})> names;

  /// Linhas recusadas, com o texto original — a tela mostra quais foram, para
  /// o secretário corrigir sem recomeçar.
  final List<String> rejected;

  int get recognized => names.length;

  bool get isEmpty => names.isEmpty;
}

/// Lê a lista de nomes colada pelo secretário, um por linha.
///
/// É regra de domínio, não conveniência de tela: 'nome e sobrenome
/// obrigatórios' é exigência do clube, e continuaria valendo numa planilha ou
/// no papel. Por isso o contador de nomes reconhecidos que a tela exibe vem
/// daqui, e não de um `split` dentro do widget.
///
/// O que a leitura resolve sozinha:
/// - linhas em branco e espaços sobrando;
/// - nome repetido na mesma colagem, mantendo a primeira ocorrência;
/// - separador por vírgula ou ponto e vírgula, comum em lista copiada de
///   planilha.
class ParseMemberList {
  const ParseMemberList();

  ParsedMemberList call(String raw) {
    final names = <({String firstName, String lastName})>[];
    final rejected = <String>[];
    final seen = <String>{};

    for (final line in raw.split(RegExp('[\n,;]'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final parsed = Member.splitFullName(trimmed);
      if (parsed == null) {
        rejected.add(trimmed);
        continue;
      }

      final key = '${parsed.firstName} ${parsed.lastName}'.toLowerCase();
      if (!seen.add(key)) continue;

      names.add(parsed);
    }

    return ParsedMemberList(names: names, rejected: rejected);
  }
}
