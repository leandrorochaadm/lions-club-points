import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'member_model.g.dart';

/// Linha da tabela `member`.
@JsonSerializable(fieldRename: FieldRename.snake)
class MemberModel {
  const MemberModel({
    required this.id,
    required this.clubId,
    required this.firstName,
    required this.lastName,
    required this.active,
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) =>
      _$MemberModelFromJson(json);

  factory MemberModel.fromEntity(Member member) => MemberModel(
    id: member.id,
    clubId: member.clubId,
    firstName: member.firstName,
    lastName: member.lastName,
    active: member.active,
  );

  final String id;
  final String clubId;
  final String firstName;
  final String lastName;
  final bool active;

  Map<String, dynamic> toJson() => _$MemberModelToJson(this);

  Map<String, dynamic> toInsertJson() => toJson()..remove('id');

  Member toEntity() => Member(
    id: id,
    clubId: clubId,
    firstName: firstName,
    lastName: lastName,
    active: active,
  );
}
