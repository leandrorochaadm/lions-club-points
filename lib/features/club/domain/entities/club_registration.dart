import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';

/// O que o banco devolve ao cadastrar um clube.
///
/// **Existe por causa de [partnerInvite].** O convite do outro dirigente é
/// emitido dentro da mesma transação do cadastro, e o aplicativo não teria como
/// conhecê-lo sem perguntar — o código é gerado no banco. Sem ele, o fundador
/// terminaria o cadastro sem nada para mandar ao parceiro, e teria de descobrir
/// sozinho, na tela de acessos, que existe um convite a copiar.
///
/// Substituiu o `secretaryHasAccess`, que dizia se o vínculo do secretário
/// havia sido criado. A pergunta deixou de existir: o vínculo do segundo
/// dirigente nasce quando **ele** aceita o convite, e não aqui.
class ClubRegistration {
  const ClubRegistration({required this.club, required this.partnerInvite});

  final Club club;

  /// Convite do cargo **oposto** ao do fundador, pronto para ser copiado.
  final PartnerInvite partnerInvite;
}
