import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';

part 'member_access_model.g.dart';

/// A `member_access` row. The account id is never read.
@JsonSerializable(createToJson: false)
class MemberAccessModel extends Equatable {
  const MemberAccessModel({
    required this.id,
    required this.clubId,
    required this.memberId,
    required this.whatsApp,
    required this.createdAt,
  });

  factory MemberAccessModel.fromJson(Map<String, dynamic> json) => _$MemberAccessModelFromJson(json);

  final String id;

  @JsonKey(name: 'club_id')
  final String clubId;

  @JsonKey(name: 'member_id')
  final String memberId;

  @JsonKey(name: 'whatsapp')
  final String whatsApp;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, clubId, memberId, whatsApp, createdAt];

  MemberAccess toEntity() =>
      MemberAccess(id: id, clubId: clubId, memberId: memberId, whatsApp: whatsApp, createdAt: createdAt);
}
