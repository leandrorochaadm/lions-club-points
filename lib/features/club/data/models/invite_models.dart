import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';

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
