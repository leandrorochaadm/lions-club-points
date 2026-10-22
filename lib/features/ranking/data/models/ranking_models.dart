import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'ranking_models.g.dart';

/// Linha devolvida por `club_ranking` / `public_ranking`. Formato das funções
/// do Supabase, mantido para o legado até o passo 27.
///
/// A função do banco também calcula `position` com `rank()`. O app **não a
/// lê**: a posição exibida é decidida por `Ranking.from`, no domínio. A coluna
/// continua existindo porque quem consulta o banco direto — planilha, suporte —
/// precisa dela.
@JsonSerializable(fieldRename: FieldRename.snake)
class MemberScoreModel {
  const MemberScoreModel({
    required this.memberId,
    required this.fullName,
    required this.points,
    required this.participations,
    this.position,
  });

  factory MemberScoreModel.fromJson(Map<String, dynamic> json) => _$MemberScoreModelFromJson(json);

  final String memberId;
  final String fullName;
  final int points;
  final int participations;

  /// Posição calculada pelo banco, com `rank()`.
  ///
  /// A lista do ranking **não** a usa — quem decide posição é `Ranking.from`,
  /// no domínio. É lida só no cabeçalho do extrato, onde não há a lista inteira
  /// em mãos para derivá-la.
  ///
  /// No banco a coluna se chama `rank_position`: `position` é palavra
  /// reservada no Postgres.
  @JsonKey(name: 'rank_position')
  final int? position;

  Map<String, dynamic> toJson() => _$MemberScoreModelToJson(this);

  MemberScore toEntity() => MemberScore(
    memberId: memberId,
    fullName: fullName,
    points: points,
    participations: participations,
  );
}

/// Linha devolvida por `member_statement` / `public_statement`. Formato das
/// funções do Supabase, mantido para o legado até o passo 27.
@JsonSerializable(fieldRename: FieldRename.snake)
class StatementEntryModel {
  const StatementEntryModel({
    required this.entryDate,
    required this.label,
    required this.points,
    this.note,
    this.cause,
  });

  factory StatementEntryModel.fromJson(Map<String, dynamic> json) => _$StatementEntryModelFromJson(json);

  final DateTime entryDate;
  final String label;
  final String? note;

  /// Nome da causa global, quando a participação se aplica a uma.
  final String? cause;
  final int points;

  Map<String, dynamic> toJson() => _$StatementEntryModelToJson(this);

  StatementEntry toEntity() => StatementEntry(
    date: entryDate,
    label: label,
    note: note,
    cause: cause,
    points: points,
  );
}

/// Linha devolvida por `public_points_table` (legado) ou lida de
/// `activity_type` no PocketBase (`fromRecord`).
@JsonSerializable(fieldRename: FieldRename.snake)
class PointsTableRowModel {
  const PointsTableRowModel({
    required this.name,
    required this.points,
    this.description,
  });

  factory PointsTableRowModel.fromJson(Map<String, dynamic> json) => _$PointsTableRowModelFromJson(json);

  factory PointsTableRowModel.fromRecord(RecordModel record) {
    final description = record.get<String>(PbFields.description, '');
    return PointsTableRowModel(
      name: record.get<String>(PbFields.name),
      description: description.isEmpty ? null : description,
      points: record.get<int>(PbFields.defaultPoints),
    );
  }

  final String name;
  final String? description;
  final int points;

  Map<String, dynamic> toJson() => _$PointsTableRowModelToJson(this);

  PointsTableRow toEntity() => PointsTableRow(
    name: name,
    description: description,
    points: points,
  );
}

/// Linha devolvida por `public_year_status` e pela tabela `lions_year_status`.
@JsonSerializable(fieldRename: FieldRename.snake)
class YearStatusModel {
  const YearStatusModel({this.closedAt, this.reopenedAt});

  factory YearStatusModel.fromJson(Map<String, dynamic> json) => _$YearStatusModelFromJson(json);

  factory YearStatusModel.fromRecord(RecordModel record) => YearStatusModel(
    closedAt: PbDate.parseInstant(record.get<String>(PbFields.closedAt, '')),
    reopenedAt: PbDate.parseInstant(record.get<String>(PbFields.reopenedAt, '')),
  );

  final DateTime? closedAt;
  final DateTime? reopenedAt;

  Map<String, dynamic> toJson() => _$YearStatusModelToJson(this);
}
