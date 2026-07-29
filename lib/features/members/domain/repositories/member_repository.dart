import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Contrato de acesso à lista de associados.
abstract interface class MemberRepository {
  /// Todos os associados do clube, ativos e fora da disputa.
  Future<Result<List<Member>>> list(String clubId);

  Future<Result<Member>> add({
    required String clubId,
    required String firstName,
    required String lastName,
  });

  /// Cadastra vários de uma vez — o primeiro uso do sistema, com a lista
  /// colada do documento do clube.
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  });

  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  });

  /// Marca como fora da disputa, ou traz de volta.
  ///
  /// Nunca exclui: a saída preserva presenças e extrato, e o retorno reativa
  /// com os pontos que já existiam.
  Future<Result<void>> setActive({
    required String memberId,
    required bool active,
  });
}
