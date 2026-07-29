import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para tipos de atividade, atividades e presença.
class ActivityRemoteDataSource with RemoteDataSource {
  const ActivityRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _typeColumns =
      'id, club_id, name, default_points, archived_at';

  static const String _activityColumns =
      'id, club_id, activity_type_id, name, date, points, canceled_at, '
      'activity_type:activity_type_id(name), attendance(count)';

  String? get _userId => _client.auth.currentUser?.id;

  // ── Tipos de atividade ────────────────────────────────────────────────────

  Future<List<ActivityTypeModel>> listTypes(
    String clubId, {
    required bool onlyOffered,
  }) => run(() async {
    var query = _client
        .from('activity_type')
        .select(_typeColumns)
        .eq('club_id', clubId);
    if (onlyOffered) query = query.isFilter('archived_at', null);
    final rows = await query.order('name');
    return rows.map(ActivityTypeModel.fromJson).toList();
  });

  Future<ActivityTypeModel> createType({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) => run(() async {
    final row = await _client
        .from('activity_type')
        .insert({
          'club_id': clubId,
          'name': name,
          'default_points': defaultPoints,
        })
        .select(_typeColumns)
        .single();
    return ActivityTypeModel.fromJson(row);
  });

  Future<ActivityTypeModel> updateType({
    required String id,
    required String name,
    required int defaultPoints,
  }) => run(() async {
    final row = await _client
        .from('activity_type')
        .update({'name': name, 'default_points': defaultPoints})
        .eq('id', id)
        .select(_typeColumns)
        .single();
    return ActivityTypeModel.fromJson(row);
  });

  Future<void> archiveType(String id) => run(() async {
    await _client
        .from('activity_type')
        .update({'archived_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  });

  // ── Atividades ────────────────────────────────────────────────────────────

  Future<List<ActivityModel>> listByYear(String clubId, int year) =>
      run(() async {
        final rows = await _client
            .from('activity')
            .select(_activityColumns)
            .eq('club_id', clubId)
            .eq('lions_year', year)
            .order('date', ascending: false);
        return rows.map(ActivityModel.fromJson).toList();
      });

  Future<ActivityModel> byId(String id) => run(() async {
    final row = await _client
        .from('activity')
        .select(_activityColumns)
        .eq('id', id)
        .single();
    return ActivityModel.fromJson(row);
  });

  Future<ActivityModel> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) => run(() async {
    final row = await _client
        .from('activity')
        .insert({
          'club_id': clubId,
          'activity_type_id': activityTypeId,
          'name': name,
          'date': _asDate(date),
          'points': points,
          'created_by': _userId,
        })
        .select(_activityColumns)
        .single();
    return ActivityModel.fromJson(row);
  });

  Future<ActivityModel> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) => run(() async {
    final row = await _client
        .from('activity')
        .update({
          'activity_type_id': activityTypeId,
          'name': name,
          'date': _asDate(date),
          'points': points,
        })
        .eq('id', id)
        .select(_activityColumns)
        .single();
    return ActivityModel.fromJson(row);
  });

  Future<void> cancel(String id) => run(() async {
    await _client
        .from('activity')
        .update({
          'canceled_at': DateTime.now().toIso8601String(),
          'canceled_by': _userId,
        })
        .eq('id', id);
  });

  // ── Presença ──────────────────────────────────────────────────────────────

  Future<Set<String>> attendanceOf(String activityId) => run(() async {
    final rows = await _client
        .from('attendance')
        .select('member_id')
        .eq('activity_id', activityId);
    return rows.map((row) => row['member_id'] as String).toSet();
  });

  /// Grava a presença da atividade inteira.
  ///
  /// Remove quem foi desmarcado e insere quem foi marcado. Não apaga tudo para
  /// reinserir: isso trocaria o autor e a data de lançamentos que não mudaram,
  /// e o histórico precisa distinguir o registro original da correção.
  Future<void> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) => run(() async {
    final current = await attendanceOf(activityId);
    final toAdd = presentMemberIds.difference(current);
    final toRemove = current.difference(presentMemberIds);

    if (toRemove.isNotEmpty) {
      await _client
          .from('attendance')
          .delete()
          .eq('activity_id', activityId)
          .inFilter('member_id', toRemove.toList());
    }

    if (toAdd.isNotEmpty) {
      await _client.from('attendance').insert([
        for (final memberId in toAdd)
          {
            'club_id': clubId,
            'activity_id': activityId,
            'member_id': memberId,
            'created_by': _userId,
          },
      ]);
    }
  });

  /// Presentes por atividade, para a exportação em planilha.
  Future<Map<String, List<String>>> attendeesByActivity(
    String clubId,
    int year,
  ) => run(() async {
    final rows = await _client
        .from('attendance')
        .select(
          'activity_id, member:member_id(first_name, last_name), '
          'activity:activity_id(lions_year)',
        )
        .eq('club_id', clubId);

    final result = <String, List<String>>{};
    for (final row in rows) {
      final activity = row['activity'] as Map<String, dynamic>?;
      if (activity == null) continue;
      if ((activity['lions_year'] as num).toInt() != year) continue;
      final member = row['member'] as Map<String, dynamic>?;
      if (member == null) continue;
      result
          .putIfAbsent(row['activity_id'] as String, () => <String>[])
          .add('${member['first_name']} ${member['last_name']}');
    }
    for (final names in result.values) {
      names.sort();
    }
    return result;
  });

  /// O Postgres guarda `date` sem hora; enviar o ISO completo faria o fuso
  /// mover a data de uma atividade lançada à noite.
  String _asDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
