import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

part 'club_access.freezed.dart';

/// Acesso de uma pessoa ao sistema do clube.
///
/// São no máximo dois por clube — um por cargo. O associado comum **não é
/// usuário do sistema**: não se cadastra, não tem senha e nunca autentica.
///
/// Conceder um acesso sempre indica qual associado da lista corresponde àquela
/// pessoa, porque é esse vínculo que a tira do ranking do ano.
@freezed
abstract class ClubAccess with _$ClubAccess {
  const factory ClubAccess({
    required String id,
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String memberName,
    required String authUserId,

    /// Como a pessoa entra: e-mail do Google ou nome de usuário. Exibido na
    /// tela de acessos para o clube saber de quem é a conta.
    String? identity,
  }) = _ClubAccess;

  const ClubAccess._();
}
