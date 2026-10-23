import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:pocketbase/pocketbase.dart';

/// Tipos, participações, presença e causas globais no PocketBase.
///
/// O servidor confere só clube, clube ativo e relação do mesmo clube. Ano
/// encerrado, teto de tipos, nomes e presença única são do domain.
class PocketBaseActivityRemoteDataSource with RemoteDataSource implements ActivityRemoteDataSource {
  const PocketBaseActivityRemoteDataSource(this._client);

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;

  static const String _activityExpand =
      '${PbFields.activityType},${PbFields.globalCause},${PbExpand.attendanceViaActivity}';

  static const String _activityFields =
      '*,${PbExpand.prefix}.${PbFields.activityType}.${PbFields.name},'
      '${PbExpand.prefix}.${PbFields.globalCause}.${PbFields.name},'
      '${PbExpand.prefix}.${PbExpand.attendanceViaActivity}.${PbFields.id}';

  static const String _yearFilter =
      '${PbFields.club} = {:club} && ${PbFields.activity}.${PbFields.lionsYear} = {:year}';

  String get _userId => _client().authStore.record?.id ?? '';

  // ── Tipos de participação ─────────────────────────────────────────────────

  @override
  Future<List<ActivityTypeModel>> listTypes(
    String clubId, {
    required bool onlyOffered,
  }) => run(() async {
    final pb = _client();
    final offered = onlyOffered ? ' && ${PbFields.archivedAt} = ""' : '';
    final records = await pb
        .collection(PbCollections.activityType)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}$offered', {'club': clubId}),
          sort: PbFields.name,
        );
    return records.map(ActivityTypeModel.fromRecord).toList();
  });

  @override
  Future<ActivityTypeModel> createType({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) => run(() async {
    final record = await _client()
        .collection(PbCollections.activityType)
        .create(
          body: ActivityTypeModel.createBody(
            clubId: clubId,
            name: name,
            defaultPoints: defaultPoints,
            description: description,
          ),
        );
    return ActivityTypeModel.fromRecord(record);
  });

  @override
  Future<ActivityTypeModel> updateType({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) => run(() async {
    final record = await _client()
        .collection(PbCollections.activityType)
        .update(
          id,
          body: ActivityTypeModel.updateBody(name: name, defaultPoints: defaultPoints, description: description),
        );
    return ActivityTypeModel.fromRecord(record);
  });

  @override
  Future<void> archiveType(String id) => run(() async {
    await _client()
        .collection(PbCollections.activityType)
        .update(id, body: {PbFields.archivedAt: PbDate.instant(DateTime.now())});
  });

  @override
  Future<void> restoreType(String id) => run(() async {
    await _client().collection(PbCollections.activityType).update(id, body: {PbFields.archivedAt: PbDate.empty});
  });

  // ── Participações ─────────────────────────────────────────────────────────

  @override
  Future<List<ActivityModel>> listByYear(String clubId, int year) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.activity)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year}', {
            'club': clubId,
            'year': year,
          }),
          sort: '-${PbFields.date}',
          expand: _activityExpand,
          fields: _activityFields,
        );
    return records.map(ActivityModel.fromRecord).toList();
  });

  @override
  Future<ActivityModel> byId(String id) => run(() async {
    final record = await _client()
        .collection(PbCollections.activity)
        .getOne(id, expand: _activityExpand, fields: _activityFields);
    return ActivityModel.fromRecord(record);
  });

  @override
  Future<ActivityModel> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => run(() async {
    final record = await _client()
        .collection(PbCollections.activity)
        .create(
          body: {
            ...ActivityModel.writeBody(
              activityTypeId: activityTypeId,
              name: name,
              date: date,
              points: points,
              note: note,
              globalCauseId: globalCauseId,
            ),
            PbFields.club: clubId,
            PbFields.createdBy: _userId,
          },
          expand: _activityExpand,
          fields: _activityFields,
        );
    return ActivityModel.fromRecord(record);
  });

  @override
  Future<ActivityModel> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => run(() async {
    // Sem `club` e sem `created_by`: o servidor recusa trocar o clube.
    final record = await _client()
        .collection(PbCollections.activity)
        .update(
          id,
          body: ActivityModel.writeBody(
            activityTypeId: activityTypeId,
            name: name,
            date: date,
            points: points,
            note: note,
            globalCauseId: globalCauseId,
          ),
          expand: _activityExpand,
          fields: _activityFields,
        );
    return ActivityModel.fromRecord(record);
  });

  @override
  Future<void> cancel(String id) => run(() async {
    await _client()
        .collection(PbCollections.activity)
        .update(
          id,
          body: {
            PbFields.canceledAt: PbDate.instant(DateTime.now()),
            PbFields.canceledBy: _userId,
          },
        );
  });

  // ── Presença ──────────────────────────────────────────────────────────────

  /// Associado → ids dos registros de presença dele na atividade.
  Future<Map<String, List<String>>> _attendanceRecords(String activityId) async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.attendance)
        .getFullList(
          filter: pb.filter('${PbFields.activity} = {:activity}', {'activity': activityId}),
          fields: '${PbFields.id},${PbFields.member}',
        );
    final result = <String, List<String>>{};
    for (final record in records) {
      result.putIfAbsent(record.get<String>(PbFields.member), () => <String>[]).add(record.id);
    }
    return result;
  }

  @override
  Future<Set<String>> attendanceOf(String activityId) => run(() async {
    return (await _attendanceRecords(activityId)).keys.toSet();
  });

  /// Grava só a diferença, num batch: ou entra tudo, ou nada. Não apaga tudo
  /// para reinserir, para não trocar o autor e a data de quem não mudou.
  @override
  Future<void> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) => run(() async {
    final current = await _attendanceRecords(activityId);
    final toRemove = current.keys.where((memberId) => !presentMemberIds.contains(memberId)).toList();
    final toAdd = presentMemberIds.where((memberId) => !current.containsKey(memberId)).toList();
    if (toRemove.isEmpty && toAdd.isEmpty) return;

    final batch = _client().createBatch();
    final attendance = batch.collection(PbCollections.attendance);
    // Apaga todas as linhas do associado, inclusive duplicatas.
    for (final memberId in toRemove) {
      for (final recordId in current[memberId]!) {
        attendance.delete(recordId);
      }
    }
    for (final memberId in toAdd) {
      attendance.create(
        body: {PbFields.club: clubId, PbFields.activity: activityId, PbFields.member: memberId},
      );
    }
    await batch.send();
  });

  @override
  Future<Map<String, List<String>>> attendeesByActivity(String clubId, int year) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.attendance)
        .getFullList(
          filter: pb.filter(_yearFilter, {'club': clubId, 'year': year}),
          expand: PbFields.member,
          fields:
              '${PbFields.activity},${PbExpand.prefix}.${PbFields.member}.${PbFields.firstName},'
              '${PbExpand.prefix}.${PbFields.member}.${PbFields.lastName}',
        );
    final result = <String, List<String>>{};
    for (final record in records) {
      final first = record.get<String?>('${PbExpand.prefix}.${PbFields.member}.${PbFields.firstName}');
      final last = record.get<String?>('${PbExpand.prefix}.${PbFields.member}.${PbFields.lastName}');
      if (first == null || last == null) continue;
      result.putIfAbsent(record.get<String>(PbFields.activity), () => <String>[]).add('$first $last');
    }
    for (final names in result.values) {
      names.sort();
    }
    return result;
  });

  @override
  Future<List<AttendanceModel>> attendancesOfYear(String clubId, int year) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.attendance)
        .getFullList(
          filter: pb.filter(_yearFilter, {'club': clubId, 'year': year}),
          fields: '${PbFields.id},${PbFields.activity},${PbFields.member}',
        );
    return records.map(AttendanceModel.fromRecord).toList();
  });

  // ── Causas globais ────────────────────────────────────────────────────────

  @override
  Future<List<GlobalCauseModel>> listGlobalCauses() => run(() async {
    final records = await _client()
        .collection(PbCollections.globalCause)
        .getFullList(filter: '${PbFields.archivedAt} = ""', sort: PbFields.name);
    return records.map(GlobalCauseModel.fromRecord).toList();
  });
}
