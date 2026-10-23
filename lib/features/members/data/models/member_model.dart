import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'member_model.g.dart';

/// Registro de `member`.
///
/// `fromJson`, `toJson` e `toInsertJson` (`club_id`) são o formato do banco
/// antigo, legado da migração; o PocketBase entra por `fromRecord`.
@JsonSerializable(fieldRename: FieldRename.snake)
class MemberModel {
  const MemberModel({
    required this.id,
    required this.clubId,
    required this.firstName,
    required this.lastName,
    required this.active,
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) => _$MemberModelFromJson(json);

  factory MemberModel.fromRecord(RecordModel record) => MemberModel(
    id: record.id,
    clubId: record.get<String>(PbFields.club),
    firstName: record.get<String>(PbFields.firstName),
    lastName: record.get<String>(PbFields.lastName),
    active: record.get<bool>(PbFields.active, false),
  );

  factory MemberModel.fromEntity(Member member) => MemberModel(
    id: member.id,
    clubId: member.clubId,
    firstName: member.firstName,
    lastName: member.lastName,
    active: member.active,
  );

  /// `active` vai explícito: campo bool ausente vale `false` no PocketBase.
  static Map<String, dynamic> createBody({
    required String clubId,
    required String firstName,
    required String lastName,
  }) => {
    PbFields.club: clubId,
    PbFields.firstName: firstName,
    PbFields.lastName: lastName,
    PbFields.active: true,
  };

  static Map<String, dynamic> nameBody({required String firstName, required String lastName}) => {
    PbFields.firstName: firstName,
    PbFields.lastName: lastName,
  };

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
