import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

part 'activity_model.g.dart';

/// Linha da tabela `activity_type`.
@JsonSerializable(fieldRename: FieldRename.snake)
class ActivityTypeModel {
  const ActivityTypeModel({
    required this.id,
    required this.clubId,
    required this.name,
    required this.defaultPoints,
    this.archivedAt,
  });

  factory ActivityTypeModel.fromJson(Map<String, dynamic> json) =>
      _$ActivityTypeModelFromJson(json);

  final String id;
  final String clubId;
  final String name;
  final int defaultPoints;
  final DateTime? archivedAt;

  Map<String, dynamic> toJson() => _$ActivityTypeModelToJson(this);

  ActivityType toEntity() => ActivityType(
    id: id,
    clubId: clubId,
    name: name,
    defaultPoints: defaultPoints,
    archivedAt: archivedAt,
  );
}

/// Linha da tabela `activity`, com o nome do tipo e a contagem de presentes
/// trazidos na mesma consulta.
///
/// A contagem vem do banco como uma lista de agregação do PostgREST
/// (`attendance(count)`); traduzi-la para um inteiro é conversão de formato,
/// não cálculo de domínio.
@JsonSerializable(fieldRename: FieldRename.snake)
class ActivityModel {
  const ActivityModel({
    required this.id,
    required this.clubId,
    required this.activityTypeId,
    required this.name,
    required this.date,
    required this.points,
    this.canceledAt,
    this.activityType,
    this.attendance,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) =>
      _$ActivityModelFromJson(json);

  final String id;
  final String clubId;
  final String activityTypeId;
  final String name;
  final DateTime date;
  final int points;
  final DateTime? canceledAt;

  /// Relação embutida: `activity_type(name)`.
  @JsonKey(name: 'activity_type')
  final Map<String, dynamic>? activityType;

  /// Relação embutida: `attendance(count)`.
  final List<Map<String, dynamic>>? attendance;

  Map<String, dynamic> toJson() => _$ActivityModelToJson(this);

  Activity toEntity() => Activity(
    id: id,
    clubId: clubId,
    activityTypeId: activityTypeId,
    typeName: (activityType?['name'] as String?) ?? '',
    name: name,
    date: date,
    points: points,
    canceledAt: canceledAt,
    attendanceCount: _count,
  );

  int get _count {
    final rows = attendance;
    if (rows == null || rows.isEmpty) return 0;
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }
}
