import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'invite_models.g.dart';

/// Resposta de `invite_preview`.
///
/// Só `status` é garantido: nos estados de recusa a função devolve o estado e
/// nada mais, de propósito — quem não vai prosseguir não precisa saber de que
/// clube se tratava. Por isso todos os demais campos são anuláveis aqui.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class InvitePreviewModel {
  const InvitePreviewModel({
    required this.status,
    this.kind,
    this.role,
    this.clubName,
    this.clubId,
  });

  factory InvitePreviewModel.fromJson(Map<String, dynamic> json) => _$InvitePreviewModelFromJson(json);

  final String status;
  final String? kind;
  final String? role;
  final String? clubName;
  final String? clubId;

  InvitePreview toEntity() => InvitePreview(
    status: InviteStatus.fromValue(status),
    kind: kind == null ? InviteKind.whenMissing : InviteKind.fromApi(kind!),
    role: role == null ? null : ClubRole.fromApi(role!),
    clubName: clubName,
    clubId: clubId,
  );
}

/// Linha de `club_invite` do tipo `partner`, como o banco a devolve.
///
/// Traz as colunas da tabela inteira; só estas quatro interessam ao domínio —
/// as demais (`note`, `created_by`, `first_name`…) são registro histórico e não
/// têm leitor na interface.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PartnerInviteModel {
  const PartnerInviteModel({
    required this.code,
    required this.role,
    this.expiresAt,
    this.claimedAt,
  });

  factory PartnerInviteModel.fromJson(Map<String, dynamic> json) => _$PartnerInviteModelFromJson(json);

  factory PartnerInviteModel.fromRecord(RecordModel record) => PartnerInviteModel(
    code: InviteCode.fromRecordId(record.id),
    role: record.get<String>(PbFields.role, ''),
    expiresAt: PbDate.parseInstant(record.get<String>(PbFields.expiresAt, '')),
    claimedAt: PbDate.parseInstant(record.get<String>(PbFields.claimedAt, '')),
  );

  final String code;
  final String role;
  final DateTime? expiresAt;
  final DateTime? claimedAt;

  PartnerInvite toEntity() => PartnerInvite(
    code: code,
    role: ClubRole.fromApi(role),
    expiresAt: expiresAt,
    claimedAt: claimedAt,
  );
}

/// Registro `club_invite_contact`: nome e WhatsApp de quem aceitou o convite.
class InviteContactModel {
  const InviteContactModel({required this.firstName, required this.lastName, required this.whatsApp});

  factory InviteContactModel.fromRecord(RecordModel record) => InviteContactModel(
    firstName: record.get<String>(PbFields.firstName, ''),
    lastName: record.get<String>(PbFields.lastName, ''),
    whatsApp: record.get<String>(PbFields.whatsapp, ''),
  );

  final String firstName;
  final String lastName;
  final String whatsApp;

  ClubInvite applyTo(ClubInvite invite) =>
      invite.copyWith(firstName: firstName, lastName: lastName, whatsApp: whatsApp);
}

/// Registro `club_invite` do PocketBase, lido sem o contato.
///
/// O id do registro é o código do convite sem prefixo.
class ClubInviteModel {
  const ClubInviteModel({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.role,
    this.clubId,
    this.clubName,
    this.expiresAt,
    this.revokedAt,
    this.claimedAt,
    this.claimedBy,
  });

  factory ClubInviteModel.fromRecord(RecordModel record) {
    String? text(String field) {
      final value = record.get<String>(field, '');
      return value.isEmpty ? null : value;
    }

    return ClubInviteModel(
      id: record.id,
      kind: record.get<String>(PbFields.kind, ''),
      role: text(PbFields.role),
      clubId: text(PbFields.club),
      clubName: text(PbFields.clubName),
      expiresAt: PbDate.parseInstant(record.get<String>(PbFields.expiresAt, '')),
      revokedAt: PbDate.parseInstant(record.get<String>(PbFields.revokedAt, '')),
      claimedAt: PbDate.parseInstant(record.get<String>(PbFields.claimedAt, '')),
      claimedBy: text(PbFields.claimedBy),
      // O servidor sempre manda `created`; o valor só evita quebrar com
      // `fields` restrito.
      createdAt:
          PbDate.parseInstant(record.get<String>(PbFields.created, '')) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String id;
  final String kind;
  final String? role;
  final String? clubId;
  final String? clubName;
  final DateTime? expiresAt;
  final DateTime? revokedAt;
  final DateTime? claimedAt;
  final String? claimedBy;
  final DateTime createdAt;

  /// Cópia com o clube fundado com este convite (`club.founder_invite`).
  ClubInviteModel withFoundedClub({required String id, required String name}) => ClubInviteModel(
    id: this.id,
    kind: kind,
    role: role,
    clubId: id,
    clubName: name,
    expiresAt: expiresAt,
    revokedAt: revokedAt,
    claimedAt: claimedAt,
    claimedBy: claimedBy,
    createdAt: createdAt,
  );

  ClubInvite toEntity() => ClubInvite(
    code: InviteCode.fromRecordId(id),
    kind: kind.isEmpty ? InviteKind.whenMissing : InviteKind.fromApi(kind),
    role: role == null ? null : ClubRole.fromApi(role!),
    clubId: clubId,
    clubName: clubName,
    expiresAt: expiresAt,
    revokedAt: revokedAt,
    claimedAt: claimedAt,
    claimedBy: claimedBy,
    createdAt: createdAt,
  );
}
