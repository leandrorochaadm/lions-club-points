import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';

part 'admin_models.g.dart';

/// Um clube na listagem do administrador.
///
/// Não reusa `ClubModel`: a consulta traz quatro colunas e uma contagem, e não
/// a linha inteira. Reusar exigiria pedir treze colunas que a lista não mostra.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AdminClubModel {
  const AdminClubModel({
    required this.id,
    required this.name,
    required this.state,
    required this.memberCount,
    this.blockedAt,
  });

  factory AdminClubModel.fromJson(Map<String, dynamic> json) => _$AdminClubModelFromJson(json);

  final String id;
  final String name;
  final String state;
  final int memberCount;
  final DateTime? blockedAt;

  AdminClub toEntity() => AdminClub(
    id: id,
    name: name,
    state: state,
    memberCount: memberCount,
    isBlocked: blockedAt != null,
  );
}

/// Uma linha de `club_invite` do tipo `founder`, como `list_founder_invites` a
/// devolve.
///
/// Os campos vêm crus, sem estado calculado: quem decide se o convite está
/// pendente, vencido, aceito ou fundou é `AdminInvite.statusAt`, no domínio.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AdminInviteModel {
  const AdminInviteModel({
    required this.code,
    this.note,
    this.createdAt,
    this.expiresAt,
    this.revokedAt,
    this.claimedAt,
    this.clubId,
    this.clubName,
    this.firstName,
    this.lastName,
  });

  factory AdminInviteModel.fromJson(Map<String, dynamic> json) => _$AdminInviteModelFromJson(json);

  final String code;
  final String? note;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? revokedAt;
  final DateTime? claimedAt;
  final String? clubId;
  final String? clubName;
  final String? firstName;
  final String? lastName;

  AdminInvite toEntity() => AdminInvite(
    code: code,
    note: note,
    createdAt: createdAt,
    expiresAt: expiresAt,
    revokedAt: revokedAt,
    claimedAt: claimedAt,
    clubId: clubId,
    clubName: clubName,
    personName: _personName,
  );

  /// Nome de quem aceitou, ou nulo enquanto ninguém aceitou. As duas colunas
  /// nascem nulas juntas, no mesmo `update` de `accept_invite`.
  String? get _personName {
    final parts = [firstName, lastName].whereType<String>().where((part) => part.isNotEmpty);
    return parts.isEmpty ? null : parts.join(' ');
  }
}

/// Quem ocupa um cargo, dentro de `admin_club_detail`.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AdminAccessModel {
  const AdminAccessModel({
    required this.role,
    required this.memberId,
    required this.memberName,
    required this.authUserId,
    this.identity,
  });

  factory AdminAccessModel.fromJson(Map<String, dynamic> json) => _$AdminAccessModelFromJson(json);

  final String role;
  final String memberId;
  final String memberName;
  final String authUserId;

  /// Nome de usuário, sem o domínio — o banco já o recorta com `split_part`.
  final String? identity;

  AdminAccess toEntity() => AdminAccess(
    role: ClubRole.fromValue(role),
    memberId: memberId,
    memberName: memberName,
    authUserId: authUserId,
    identity: identity,
  );
}

/// Resposta de `admin_club_detail`.
///
/// **`club` e `members` chegam como linhas inteiras**, e por isso reusam
/// `ClubModel` e `MemberModel`: os dois exigem todos os campos, e uma seleção
/// parcial quebraria a conversão com um erro de tipo — que, por não ser erro do
/// Postgres, escaparia da tradução do `error_mapper` e chegaria à tela como
/// "erro inesperado".
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AdminClubDetailModel {
  const AdminClubDetailModel({
    required this.club,
    required this.accesses,
    required this.members,
    required this.closedYears,
    this.pendingPartnerInvite,
  });

  factory AdminClubDetailModel.fromJson(Map<String, dynamic> json) => _$AdminClubDetailModelFromJson(json);

  final ClubModel club;
  final List<AdminAccessModel> accesses;
  final List<MemberModel> members;

  /// Anos de início dos anos leonísticos encerrados — `2026` é `2026-2027`.
  final List<int> closedYears;
  final PartnerInviteModel? pendingPartnerInvite;

  AdminClubDetail toEntity() => AdminClubDetail(
    club: club.toEntity(),
    accesses: accesses.map((access) => access.toEntity()).toList(),
    members: members.map((member) => member.toEntity()).toList(),
    closedYears: closedYears.map(LionsYear.new).toList(),
    pendingPartnerInvite: pendingPartnerInvite?.toEntity(),
  );
}
