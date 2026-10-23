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

  /// Cadastra os nomes que ainda não existem no clube (`MemberNames.notTaken`)
  /// e devolve só os criados.
  ///
  /// Nome já cadastrado é ignorado, nunca vira falha: o secretário cola a lista
  /// do clube, e parte dela pode já existir. A operação é atômica: ou todos os
  /// novos entram, ou nenhum.
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  });

  /// Corrige o nome. O servidor não confere duplicidade; quem confere é
  /// `ManageMembers`.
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
