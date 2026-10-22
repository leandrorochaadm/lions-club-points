import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'public_snapshot_models.g.dart';

/// Campos `json` de `public_club` e `public_year`.
///
/// O formato dentro do `json` é do app: só o app lê e grava, então ele pode
/// mudar sem migration. Campo `json` vazio ou ausente vira lista/mapa vazio.

/// Extrato gravado no `public_year.statements`, com a posição já calculada.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class PublicStatementModel {
  const PublicStatementModel({
    required this.memberName,
    required this.entries,
    this.position,
  });

  factory PublicStatementModel.fromJson(Map<String, dynamic> json) => _$PublicStatementModelFromJson(json);

  factory PublicStatementModel.fromEntity(Statement statement) => PublicStatementModel(
    memberName: statement.memberName,
    position: statement.position,
    entries: [
      for (final entry in statement.entries)
        StatementEntryModel(
          entryDate: entry.date,
          label: entry.label,
          note: entry.note,
          cause: entry.cause,
          points: entry.points,
        ),
    ],
  );

  final String memberName;
  final int? position;
  final List<StatementEntryModel> entries;

  Map<String, dynamic> toJson() => _$PublicStatementModelToJson(this);

  Statement toEntity({required String memberId, required LionsYear year}) => Statement(
    memberId: memberId,
    memberName: memberName,
    year: year,
    entries: entries.map((entry) => entry.toEntity()).toList(),
    position: position,
  );
}

/// Registro de `public_club`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class PublicClubSnapshotModel {
  const PublicClubSnapshotModel({
    required this.clubId,
    required this.name,
    required this.pointsTable,
    required this.years,
  });

  factory PublicClubSnapshotModel.fromJson(Map<String, dynamic> json) => _$PublicClubSnapshotModelFromJson(json);

  factory PublicClubSnapshotModel.fromRecord(RecordModel record) => PublicClubSnapshotModel.fromJson({
    ...record.data,
    PbFields.pointsTable: _list(record.data[PbFields.pointsTable]),
    PbFields.years: _list(record.data[PbFields.years]),
  });

  factory PublicClubSnapshotModel.fromEntity(PublicClubSnapshot snapshot) => PublicClubSnapshotModel(
    clubId: snapshot.clubId,
    name: snapshot.name,
    pointsTable: [
      for (final row in snapshot.pointsTable.rows)
        PointsTableRowModel(name: row.name, description: row.description, points: row.points),
    ],
    years: [for (final year in snapshot.years) year.startYear],
  );

  @JsonKey(name: PbFields.club)
  final String clubId;
  final String name;
  final List<PointsTableRowModel> pointsTable;
  final List<int> years;

  Map<String, dynamic> toJson() => _$PublicClubSnapshotModelToJson(this);

  PublicClubSnapshot toEntity() => PublicClubSnapshot(
    clubId: clubId,
    name: name,
    pointsTable: PointsTable.from(pointsTable.map((row) => row.toEntity()).toList()),
    years: years.map(LionsYear.new).toList(),
  );
}

/// Registro de `public_year`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class PublicYearSnapshotModel {
  const PublicYearSnapshotModel({
    required this.clubId,
    required this.lionsYear,
    required this.status,
    required this.scores,
    required this.statements,
  });

  factory PublicYearSnapshotModel.fromJson(Map<String, dynamic> json) => _$PublicYearSnapshotModelFromJson(json);

  factory PublicYearSnapshotModel.fromRecord(RecordModel record) => PublicYearSnapshotModel.fromJson({
    ...record.data,
    PbFields.status: _map(record.data[PbFields.status]),
    PbFields.scores: _list(record.data[PbFields.scores]),
    PbFields.statements: _map(record.data[PbFields.statements]),
  });

  factory PublicYearSnapshotModel.fromEntity(PublicYearSnapshot snapshot) => PublicYearSnapshotModel(
    clubId: snapshot.clubId,
    lionsYear: snapshot.year.startYear,
    status: YearStatusModel(closedAt: snapshot.status.closedAt, reopenedAt: snapshot.status.reopenedAt),
    scores: [
      for (final score in snapshot.scores)
        MemberScoreModel(
          memberId: score.memberId,
          fullName: score.fullName,
          points: score.points,
          participations: score.participations,
        ),
    ],
    statements: {
      for (final entry in snapshot.statements.entries) entry.key: PublicStatementModel.fromEntity(entry.value),
    },
  );

  @JsonKey(name: PbFields.club)
  final String clubId;
  final int lionsYear;
  final YearStatusModel status;
  final List<MemberScoreModel> scores;
  final Map<String, PublicStatementModel> statements;

  Map<String, dynamic> toJson() => _$PublicYearSnapshotModelToJson(this);

  PublicYearSnapshot toEntity() {
    final year = LionsYear(lionsYear);
    return PublicYearSnapshot(
      clubId: clubId,
      year: year,
      status: YearStatus(year: year, closedAt: status.closedAt, reopenedAt: status.reopenedAt),
      scores: scores.map((score) => score.toEntity()).toList(),
      statements: {
        for (final entry in statements.entries) entry.key: entry.value.toEntity(memberId: entry.key, year: year),
      },
    );
  }
}

List<dynamic> _list(Object? raw) => raw is List ? raw : const <dynamic>[];

Map<String, dynamic> _map(Object? raw) => raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
