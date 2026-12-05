import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';

part 'activity_model.g.dart';

/// Linha da tabela `activity_type`.
@JsonSerializable(fieldRename: FieldRename.snake)
class ActivityTypeModel {
  const ActivityTypeModel({
    required this.id,
    required this.clubId,
    required this.name,
    required this.defaultPoints,
    this.description,
    this.archivedAt,
    this.countsForStreak = false,
  });

  factory ActivityTypeModel.fromJson(Map<String, dynamic> json) => _$ActivityTypeModelFromJson(json);

  final String id;
  final String clubId;
  final String name;
  final int defaultPoints;
  final String? description;
  final DateTime? archivedAt;

  // REQ-082
  @JsonKey(defaultValue: false)
  final bool countsForStreak;

  Map<String, dynamic> toJson() => _$ActivityTypeModelToJson(this);

  ActivityType toEntity() => ActivityType(
    id: id,
    clubId: clubId,
    name: name,
    defaultPoints: defaultPoints,
    description: description,
    archivedAt: archivedAt,
    countsForStreak: countsForStreak,
  );
}

/// Linha da tabela `global_cause`.
///
/// **Não tem `clubId`**, e é a única do aplicativo assim: a lista é do Lions
/// Internacional, igual para todo clube.
@JsonSerializable(fieldRename: FieldRename.snake)
class GlobalCauseModel {
  const GlobalCauseModel({
    required this.id,
    required this.name,
    this.archivedAt,
  });

  factory GlobalCauseModel.fromJson(Map<String, dynamic> json) => _$GlobalCauseModelFromJson(json);

  final String id;
  final String name;
  final DateTime? archivedAt;

  Map<String, dynamic> toJson() => _$GlobalCauseModelToJson(this);

  GlobalCause toEntity() => GlobalCause(id: id, name: name, archivedAt: archivedAt);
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
    this.endDate,
    required this.points,
    this.canceledAt,
    this.note,
    this.globalCauseId,
    this.activityType,
    this.globalCause,
    this.attendance,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) => _$ActivityModelFromJson(json);

  final String id;
  final String clubId;
  final String activityTypeId;
  final String name;

  /// Column `date`: the start date of the activity.
  final DateTime date;

  /// Column `end_date`. Null when the row does not bring it.
  final DateTime? endDate;
  final int points;
  final DateTime? canceledAt;
  final String? note;
  final String? globalCauseId;

  /// Relação embutida: `activity_type(name)`.
  @JsonKey(name: 'activity_type')
  final Map<String, dynamic>? activityType;

  /// Relação embutida: `global_cause(name)`. Nula quando a participação não se
  /// aplica a causa nenhuma, que é o caso da maioria.
  @JsonKey(name: 'global_cause')
  final Map<String, dynamic>? globalCause;

  /// Relação embutida: `attendance(count)`.
  final List<Map<String, dynamic>>? attendance;

  Map<String, dynamic> toJson() => _$ActivityModelToJson(this);

  Activity toEntity() => Activity(
    id: id,
    clubId: clubId,
    activityTypeId: activityTypeId,
    typeName: (activityType?['name'] as String?) ?? '',
    name: name,
    startDate: date,
    // REQ-051: without an end date, the activity lasts a single day.
    endDate: endDate ?? date,
    points: points,
    canceledAt: canceledAt,
    note: note,
    globalCauseId: globalCauseId,
    globalCauseName: globalCause?['name'] as String?,
    attendanceCount: _count,
  );

  int get _count {
    final rows = attendance;
    if (rows == null || rows.isEmpty) return 0;
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }
}
