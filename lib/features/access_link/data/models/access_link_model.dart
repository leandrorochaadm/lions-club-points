import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';

part 'access_link_model.g.dart';

/// An `access_link` row. The token and its hash are never read here.
@JsonSerializable(createToJson: false)
class AccessLinkModel extends Equatable {
  const AccessLinkModel({
    required this.id,
    required this.clubId,
    required this.memberId,
    required this.createdAt,
    this.usedAt,
    this.usedWhatsApp,
    this.revokedAt,
  });

  factory AccessLinkModel.fromJson(Map<String, dynamic> json) => _$AccessLinkModelFromJson(json);

  final String id;

  @JsonKey(name: 'club_id')
  final String clubId;

  @JsonKey(name: 'member_id')
  final String memberId;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  @JsonKey(name: 'used_at')
  final DateTime? usedAt;

  @JsonKey(name: 'used_whatsapp')
  final String? usedWhatsApp;

  @JsonKey(name: 'revoked_at')
  final DateTime? revokedAt;

  @override
  List<Object?> get props => [id, clubId, memberId, createdAt, usedAt, usedWhatsApp, revokedAt];

  AccessLink toEntity() => AccessLink(
    id: id,
    clubId: clubId,
    memberId: memberId,
    createdAt: createdAt,
    usedAt: usedAt,
    usedWhatsApp: usedWhatsApp,
    revokedAt: revokedAt,
  );
}
