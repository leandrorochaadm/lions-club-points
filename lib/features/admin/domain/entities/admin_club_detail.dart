import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'admin_club_detail.freezed.dart';

/// Tudo o que a tela de detalhe de um clube mostra, numa leitura só.
///
/// **Uma chamada, porque é uma tela.** Quatro consultas separadas fariam a tela
/// chegar em quatro tempos, cada seção piscando na sua vez — e é a tela que o
/// administrador abre justamente quando algo deu errado e ele precisa entender
/// o quadro inteiro.
///
/// Reusa `Club`, `Member` e `PartnerInvite` das outras features. Isso é
/// legítimo: são importações de `domain` para `domain`, na direção "para
/// dentro". O que não se faz é importar o **provider** de outra feature.
@freezed
abstract class AdminClubDetail with _$AdminClubDetail {
  const factory AdminClubDetail({
    required Club club,

    /// Quem ocupa cada cargo. Vem vazia quando o clube perdeu os dois acessos —
    /// que é o caso que traz o administrador até aqui.
    required List<AdminAccess> accesses,

    /// Os associados **ativos**, para escolher quem passa a ocupar um cargo sem
    /// uma segunda ida ao banco.
    required List<Member> members,

    /// Só os anos de fato encerrados. É o que permite oferecer reabertura
    /// apenas do que existe: reabrir um ano que nunca foi encerrado é uma
    /// escrita que não afeta linha nenhuma e não avisa.
    required List<LionsYear> closedYears,

    /// O convite de parceiro em aberto do clube, se houver.
    PartnerInvite? pendingPartnerInvite,
  }) = _AdminClubDetail;

  const AdminClubDetail._();

  /// O acesso do cargo, ou `null` quando ele está vago.
  ///
  /// Mora aqui, e não na tela, porque a tela não deve percorrer lista para
  /// descobrir o que a entidade sabe responder.
  AdminAccess? accessFor(ClubRole role) => accesses.where((access) => access.role == role).firstOrNull;
}

/// Quem ocupa um cargo no clube, visto pelo administrador.
@freezed
abstract class AdminAccess with _$AdminAccess {
  const factory AdminAccess({
    required ClubRole role,
    required String memberId,
    required String memberName,

    /// A conta no provedor de autenticação. É o que `restoreAccess` reaproveita
    /// ao apontar o cargo para outro associado.
    required String authUserId,

    /// Como a pessoa entra: o nome de usuário, **sem** o domínio.
    ///
    /// Todo login do sistema é um endereço sintético em `@clube.invalid`;
    /// mostrar o domínio seria exibir algo que não existe fora do provedor. É o
    /// mesmo recorte que `ClubAccess.identity` e `reset_club_access` já fazem.
    String? identity,
  }) = _AdminAccess;

  const AdminAccess._();
}
