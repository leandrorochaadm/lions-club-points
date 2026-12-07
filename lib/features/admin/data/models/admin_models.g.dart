// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'admin_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminClubModel _$AdminClubModelFromJson(Map<String, dynamic> json) =>
    AdminClubModel(
      id: json['id'] as String,
      name: json['name'] as String,
      state: json['state'] as String,
      memberCount: (json['member_count'] as num).toInt(),
      blockedAt: json['blocked_at'] == null
          ? null
          : DateTime.parse(json['blocked_at'] as String),
    );

AdminInviteModel _$AdminInviteModelFromJson(Map<String, dynamic> json) =>
    AdminInviteModel(
      code: json['code'] as String,
      note: json['note'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
      revokedAt: json['revoked_at'] == null
          ? null
          : DateTime.parse(json['revoked_at'] as String),
      claimedAt: json['claimed_at'] == null
          ? null
          : DateTime.parse(json['claimed_at'] as String),
      clubId: json['club_id'] as String?,
      clubName: json['club_name'] as String?,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
    );

AdminAccessModel _$AdminAccessModelFromJson(Map<String, dynamic> json) =>
    AdminAccessModel(
      role: json['role'] as String,
      memberId: json['member_id'] as String,
      memberName: json['member_name'] as String,
      authUserId: json['auth_user_id'] as String,
      identity: json['identity'] as String?,
    );

AdminClubDetailModel _$AdminClubDetailModelFromJson(
  Map<String, dynamic> json,
) => AdminClubDetailModel(
  club: ClubModel.fromJson(json['club'] as Map<String, dynamic>),
  accesses: (json['accesses'] as List<dynamic>)
      .map((e) => AdminAccessModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  members: (json['members'] as List<dynamic>)
      .map((e) => MemberModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  closedYears: (json['closed_years'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
  pendingPartnerInvite: json['pending_partner_invite'] == null
      ? null
      : PartnerInviteModel.fromJson(
          json['pending_partner_invite'] as Map<String, dynamic>,
        ),
);
