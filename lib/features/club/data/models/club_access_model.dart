import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

/// Registro de `club_access`, com o nome do associado vindo do `expand`.
class ClubAccessModel {
  const ClubAccessModel({
    required this.id,
    required this.clubId,
    required this.role,
    required this.memberId,
    required this.memberName,
    required this.authUserId,
  });

  factory ClubAccessModel.fromRecord(RecordModel record) {
    const memberPath = '${PbExpand.prefix}.${PbFields.member}';
    final first = record.get<String>('$memberPath.${PbFields.firstName}', '');
    final last = record.get<String>('$memberPath.${PbFields.lastName}', '');
    return ClubAccessModel(
      id: record.id,
      clubId: record.get<String>(PbFields.club),
      role: record.get<String>(PbFields.role),
      memberId: record.get<String>(PbFields.member, ''),
      memberName: '$first $last'.trim(),
      authUserId: record.get<String>(PbFields.user),
    );
  }

  final String id;
  final String clubId;
  final String role;
  final String memberId;
  final String memberName;
  final String authUserId;

  ClubAccess toEntity() => ClubAccess(
    id: id,
    clubId: clubId,
    role: ClubRole.fromApi(role),
    memberId: memberId,
    memberName: memberName,
    authUserId: authUserId,
  );
}
