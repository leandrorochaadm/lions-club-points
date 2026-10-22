import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'admin_models.g.dart';

/// Um clube na listagem do administrador.
///
/// Não reusa `ClubModel`: a consulta traz quatro campos e uma contagem, e não
/// o registro inteiro. Reusar exigiria pedir treze campos que a lista não mostra.
///
/// `fromJson` é o formato legado (legado da migração); `fromRecord` é a leitura do
/// PocketBase.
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

  factory AdminClubModel.fromRecord(RecordModel record, {required int memberCount}) => AdminClubModel(
    id: record.id,
    name: record.get<String>(PbFields.name),
    state: record.get<String>(PbFields.state),
    memberCount: memberCount,
    blockedAt: PbDate.parseInstant(record.get<String>(PbFields.blockedAt)),
  );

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

/// Um registro de `club_invite` do tipo `founder`, com o contato e o clube.
///
/// `fromJson` é o formato legado (legado da migração); `fromRecord` é a leitura do
/// PocketBase.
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

  factory AdminInviteModel.fromRecord(RecordModel invite, {RecordModel? contact, RecordModel? club}) {
    String? text(RecordModel? record, String field) {
      final value = record?.get<String>(field, '') ?? '';
      return value.isEmpty ? null : value;
    }

    DateTime? instant(String field) => PbDate.parseInstant(invite.get<String>(field, ''));

    return AdminInviteModel(
      code: InviteCode.fromRecordId(invite.id),
      note: text(invite, PbFields.note),
      createdAt: instant(PbFields.created),
      expiresAt: instant(PbFields.expiresAt),
      revokedAt: instant(PbFields.revokedAt),
      claimedAt: instant(PbFields.claimedAt),
      clubId: club?.id,
      clubName: text(club, PbFields.name),
      firstName: text(contact, PbFields.firstName),
      lastName: text(contact, PbFields.lastName),
    );
  }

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

/// Quem ocupa um cargo, no detalhe do clube.
///
/// `fromJson` é o formato legado (legado da migração); `fromRecord` é a leitura do
/// PocketBase.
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

  factory AdminAccessModel.fromRecord(RecordModel record) {
    const memberPath = '${PbExpand.prefix}.${PbFields.member}';
    String text(String path) => record.get<String>(path, '');
    final email = text('${PbExpand.prefix}.${PbFields.user}.${PbFields.email}');
    final at = email.indexOf('@');
    return AdminAccessModel(
      role: record.get<String>(PbFields.role),
      memberId: record.get<String>(PbFields.member),
      memberName: '${text('$memberPath.${PbFields.firstName}')} ${text('$memberPath.${PbFields.lastName}')}',
      authUserId: record.get<String>(PbFields.user),
      identity: email.isEmpty ? null : (at < 0 ? email : email.substring(0, at)),
    );
  }

  final String role;
  final String memberId;
  final String memberName;
  final String authUserId;

  /// Nome de usuário, sem o domínio.
  final String? identity;

  AdminAccess toEntity() => AdminAccess(
    role: ClubRole.fromApi(role),
    memberId: memberId,
    memberName: memberName,
    authUserId: authUserId,
    identity: identity,
  );
}

/// Tudo o que o detalhe de um clube mostra.
///
/// **`club` e `members` chegam como registros inteiros**, e por isso reusam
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
