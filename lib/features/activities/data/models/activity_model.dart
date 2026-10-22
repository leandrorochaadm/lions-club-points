import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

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
  });

  factory ActivityTypeModel.fromJson(Map<String, dynamic> json) => _$ActivityTypeModelFromJson(json);

  factory ActivityTypeModel.fromRecord(RecordModel record) => ActivityTypeModel(
    id: record.id,
    clubId: record.get<String>(PbFields.club),
    name: record.get<String>(PbFields.name),
    defaultPoints: record.get<int>(PbFields.defaultPoints),
    description: _nullIfEmpty(record.get<String>(PbFields.description)),
    archivedAt: PbDate.parseInstant(record.get<String>(PbFields.archivedAt)),
  );

  /// Corpo do `create`. `description` vai sempre, vazia quando nula.
  static Map<String, dynamic> createBody({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) => {
    PbFields.club: clubId,
    ...updateBody(name: name, defaultPoints: defaultPoints, description: description),
  };

  /// Corpo do `update`. A chave `description` vai mesmo nula: no `PATCH`, chave
  /// ausente é "não mexa", e apagar a descrição na tela não a apagaria.
  static Map<String, dynamic> updateBody({
    required String name,
    required int defaultPoints,
    String? description,
  }) => {
    PbFields.name: name,
    PbFields.description: description ?? PbDate.empty,
    PbFields.defaultPoints: defaultPoints,
  };

  final String id;
  final String clubId;
  final String name;
  final int defaultPoints;
  final String? description;
  final DateTime? archivedAt;

  Map<String, dynamic> toJson() => _$ActivityTypeModelToJson(this);

  ActivityType toEntity() => ActivityType(
    id: id,
    clubId: clubId,
    name: name,
    defaultPoints: defaultPoints,
    description: description,
    archivedAt: archivedAt,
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

  factory GlobalCauseModel.fromRecord(RecordModel record) => GlobalCauseModel(
    id: record.id,
    name: record.get<String>(PbFields.name),
    archivedAt: PbDate.parseInstant(record.get<String>(PbFields.archivedAt)),
  );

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
    required this.points,
    this.canceledAt,
    this.note,
    this.globalCauseId,
    this.activityType,
    this.globalCause,
    this.attendance,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) => _$ActivityModelFromJson(json);

  /// Lê o registro do PocketBase com `expand` de tipo, causa e presenças.
  factory ActivityModel.fromRecord(RecordModel record) {
    final typeName = record.get<String>(_typeNamePath);
    final causeName = record.get<String>(_causeNamePath);
    final attendees = record.get<List<dynamic>>('${PbExpand.prefix}.${PbExpand.attendanceViaActivity}', const []);
    return ActivityModel(
      id: record.id,
      clubId: record.get<String>(PbFields.club),
      activityTypeId: record.get<String>(PbFields.activityType),
      name: record.get<String>(PbFields.name),
      date: PbDate.parseDay(record.get<String>(PbFields.date)),
      points: record.get<int>(PbFields.points),
      canceledAt: PbDate.parseInstant(record.get<String>(PbFields.canceledAt)),
      note: _nullIfEmpty(record.get<String>(PbFields.note)),
      globalCauseId: _nullIfEmpty(record.get<String>(PbFields.globalCause)),
      // Ponte com o formato antigo; simplificada no passo 27.
      activityType: {PbFields.name: typeName},
      globalCause: causeName.isEmpty ? null : {PbFields.name: causeName},
      attendance: [
        {'count': attendees.length},
      ],
    );
  }

  static const String _typeNamePath = '${PbExpand.prefix}.${PbFields.activityType}.${PbFields.name}';
  static const String _causeNamePath = '${PbExpand.prefix}.${PbFields.globalCause}.${PbFields.name}';

  /// Corpo de `create`/`update`. As chaves opcionais vão sempre (vazias quando
  /// nulas): no `PATCH`, chave ausente é "não mexa". O ano leonístico sai da
  /// data, a mesma regra de [Activity.lionsYear].
  static Map<String, dynamic> writeBody({
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => {
    PbFields.activityType: activityTypeId,
    PbFields.name: name,
    PbFields.date: PbDate.day(date),
    PbFields.lionsYear: LionsYear.fromDate(date).startYear,
    PbFields.points: points,
    PbFields.note: note ?? PbDate.empty,
    PbFields.globalCause: globalCauseId ?? PbDate.empty,
  };

  final String id;
  final String clubId;
  final String activityTypeId;
  final String name;
  final DateTime date;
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
    date: date,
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

/// Registro da coleção `attendance`: um associado numa atividade.
class AttendanceModel {
  const AttendanceModel({required this.activityId, required this.memberId});

  factory AttendanceModel.fromRecord(RecordModel record) => AttendanceModel(
    activityId: record.get<String>(PbFields.activity),
    memberId: record.get<String>(PbFields.member),
  );

  final String activityId;
  final String memberId;

  Attendance toEntity() => Attendance(activityId: activityId, memberId: memberId);
}

/// Texto vazio do PocketBase vira `null`.
String? _nullIfEmpty(String value) => value.isEmpty ? null : value;
