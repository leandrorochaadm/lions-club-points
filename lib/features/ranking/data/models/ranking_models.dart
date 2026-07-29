import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

part 'ranking_models.g.dart';

/// Linha devolvida por `club_ranking` / `public_ranking`.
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

  factory MemberScoreModel.fromJson(Map<String, dynamic> json) =>
      _$MemberScoreModelFromJson(json);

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

/// Linha devolvida por `member_statement` / `public_statement`.
@JsonSerializable(fieldRename: FieldRename.snake)
class StatementEntryModel {
  const StatementEntryModel({
    required this.entryDate,
    required this.kind,
    required this.label,
    required this.points,
    this.note,
  });

  factory StatementEntryModel.fromJson(Map<String, dynamic> json) =>
      _$StatementEntryModelFromJson(json);

  final DateTime entryDate;

  /// `attendance` ou `bonus`.
  final String kind;
  final String label;
  final String? note;
  final int points;

  Map<String, dynamic> toJson() => _$StatementEntryModelToJson(this);

  StatementEntry toEntity() => StatementEntry(
    date: entryDate,
    kind: ParticipationKind.fromValue(kind),
    label: label,
    note: note,
    points: points,
  );
}

/// Linha devolvida por `public_points_table`.
@JsonSerializable(fieldRename: FieldRename.snake)
class PointsTableRowModel {
  const PointsTableRowModel({
    required this.kind,
    required this.name,
    required this.points,
  });

  factory PointsTableRowModel.fromJson(Map<String, dynamic> json) =>
      _$PointsTableRowModelFromJson(json);

  /// `activity_type` ou `bonus_reason`.
  final String kind;
  final String name;
  final int points;

  Map<String, dynamic> toJson() => _$PointsTableRowModelToJson(this);

  bool get isActivityType => kind == 'activity_type';

  PointsTableRow toEntity() => PointsTableRow(name: name, points: points);
}

/// Linha devolvida por `public_year_status` e pela tabela `lions_year_status`.
@JsonSerializable(fieldRename: FieldRename.snake)
class YearStatusModel {
  const YearStatusModel({this.closedAt, this.reopenedAt});

  factory YearStatusModel.fromJson(Map<String, dynamic> json) =>
      _$YearStatusModelFromJson(json);

  final DateTime? closedAt;
  final DateTime? reopenedAt;

  Map<String, dynamic> toJson() => _$YearStatusModelToJson(this);
}
