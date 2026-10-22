// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_snapshot_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicStatementModel _$PublicStatementModelFromJson(
  Map<String, dynamic> json,
) => PublicStatementModel(
  memberName: json['member_name'] as String,
  entries: (json['entries'] as List<dynamic>)
      .map((e) => StatementEntryModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  position: (json['position'] as num?)?.toInt(),
);

Map<String, dynamic> _$PublicStatementModelToJson(
  PublicStatementModel instance,
) => <String, dynamic>{
  'member_name': instance.memberName,
  'position': instance.position,
  'entries': instance.entries.map((e) => e.toJson()).toList(),
};

PublicClubSnapshotModel _$PublicClubSnapshotModelFromJson(
  Map<String, dynamic> json,
) => PublicClubSnapshotModel(
  clubId: json['club'] as String,
  name: json['name'] as String,
  pointsTable: (json['points_table'] as List<dynamic>)
      .map((e) => PointsTableRowModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  years: (json['years'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
);

Map<String, dynamic> _$PublicClubSnapshotModelToJson(
  PublicClubSnapshotModel instance,
) => <String, dynamic>{
  'club': instance.clubId,
  'name': instance.name,
  'points_table': instance.pointsTable.map((e) => e.toJson()).toList(),
  'years': instance.years,
};

PublicYearSnapshotModel _$PublicYearSnapshotModelFromJson(
  Map<String, dynamic> json,
) => PublicYearSnapshotModel(
  clubId: json['club'] as String,
  lionsYear: (json['lions_year'] as num).toInt(),
  status: YearStatusModel.fromJson(json['status'] as Map<String, dynamic>),
  scores: (json['scores'] as List<dynamic>)
      .map((e) => MemberScoreModel.fromJson(e as Map<String, dynamic>))
      .toList(),
  statements: (json['statements'] as Map<String, dynamic>).map(
    (k, e) =>
        MapEntry(k, PublicStatementModel.fromJson(e as Map<String, dynamic>)),
  ),
);

Map<String, dynamic> _$PublicYearSnapshotModelToJson(
  PublicYearSnapshotModel instance,
) => <String, dynamic>{
  'club': instance.clubId,
  'lions_year': instance.lionsYear,
  'status': instance.status.toJson(),
  'scores': instance.scores.map((e) => e.toJson()).toList(),
  'statements': instance.statements.map((k, e) => MapEntry(k, e.toJson())),
};
