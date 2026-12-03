import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

part 'membership_request_model.g.dart';

/// A `membership_request` row. The password hash is never read.
@JsonSerializable(createToJson: false)
class MembershipRequestModel extends Equatable {
  const MembershipRequestModel({
    required this.id,
    required this.clubId,
    required this.fullName,
    required this.whatsApp,
    required this.status,
    required this.createdAt,
    this.decidedAt,
    this.clubName,
  });

  factory MembershipRequestModel.fromJson(Map<String, dynamic> json) => _$MembershipRequestModelFromJson(json);

  final String id;

  @JsonKey(name: 'club_id')
  final String clubId;

  @JsonKey(name: 'full_name')
  final String fullName;

  @JsonKey(name: 'whatsapp')
  final String whatsApp;

  @JsonKey(fromJson: MembershipRequestStatus.fromApi)
  final MembershipRequestStatus status;

  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  @JsonKey(name: 'decided_at')
  final DateTime? decidedAt;

  @JsonKey(name: 'club_name')
  final String? clubName;

  @override
  List<Object?> get props => [id, clubId, fullName, whatsApp, status, createdAt, decidedAt, clubName];

  MembershipRequest toEntity() => MembershipRequest(
    id: id,
    clubId: clubId,
    fullName: fullName,
    whatsApp: whatsApp,
    status: status,
    createdAt: createdAt,
    decidedAt: decidedAt,
    clubName: clubName,
  );
}
