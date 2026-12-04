import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';

part 'member_access_model.g.dart';

/// A `member_access` row, or a `my_member_access()` row. The account id is never read.
@JsonSerializable(createToJson: false)
class MemberAccessModel extends Equatable {
  const MemberAccessModel({
    required this.id,
    required this.clubId,
    required this.memberId,
    required this.whatsApp,
    required this.createdAt,
    this.clubName,
    this.clubSlug,
    this.memberName,
    this.clubTimeZone,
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

  @JsonKey(name: 'club_name')
  final String? clubName;

  @JsonKey(name: 'club_slug')
  final String? clubSlug;

  @JsonKey(name: 'member_name')
  final String? memberName;

  @JsonKey(name: 'club_time_zone')
  final String? clubTimeZone;

  @override
  List<Object?> get props => [id, clubId, memberId, whatsApp, createdAt, clubName, clubSlug, memberName, clubTimeZone];

  MemberAccess toEntity() => MemberAccess(
    id: id,
    clubId: clubId,
    memberId: memberId,
    whatsApp: whatsApp,
    createdAt: createdAt,
    clubName: clubName,
    clubSlug: clubSlug,
    memberName: memberName,
    // REQ-019
    timeZone: switch (clubTimeZone) {
      null => ClubTimeZone.saoPaulo,
      final value => ClubTimeZone.fromApi(value),
    },
  );
}
