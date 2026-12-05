import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/board_attendance_launch.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para tipos de participação, participações, presença e
/// causas globais.
class ActivityRemoteDataSource with RemoteDataSource {
  const ActivityRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _typeColumns = 'id, club_id, name, description, default_points, archived_at, counts_for_streak';

  static const String _activityColumns =
      'id, club_id, activity_type_id, name, date, end_date, points, canceled_at, note, '
      'global_cause_id, activity_type:activity_type_id(name), '
      'global_cause:global_cause_id(name), attendance(count)';

  /// The columns that allow only one attendance of a member per day of an activity.
  // REQ-045
  static const String attendanceUniqueColumns = 'activity_id,member_id,day';

  String? get _userId => _client.auth.currentUser?.id;

  // ── Tipos de participação ─────────────────────────────────────────────────

  Future<List<ActivityTypeModel>> listTypes(
    String clubId, {
    required bool onlyOffered,
  }) => run(() async {
    var query = _client.from('activity_type').select(_typeColumns).eq('club_id', clubId);
    if (onlyOffered) query = query.isFilter('archived_at', null);
    final rows = await query.order('name');
    return rows.map(ActivityTypeModel.fromJson).toList();
  });

  Future<ActivityTypeModel> createType({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) => run(() async {
    final row = await _client
        .from('activity_type')
        .insert({
          'club_id': clubId,
          'name': name,
          'description': description,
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
    String? description,
  }) => run(() async {
    final row = await _client
        .from('activity_type')
        // `description` entra mesmo quando é nula: sem a chave no mapa, o
        // PostgREST deixa o valor anterior de pé, e apagar a descrição na tela
        // não a apagaria no banco.
        .update({
          'name': name,
          'description': description,
          'default_points': defaultPoints,
        })
        .eq('id', id)
        .select(_typeColumns)
        .single();
    return ActivityTypeModel.fromJson(row);
  });

  Future<void> archiveType(String id) => run(() async {
    await _client.from('activity_type').update({'archived_at': DateTime.now().toIso8601String()}).eq('id', id);
  });

  /// Limpa `archived_at`. O gatilho `activity_type_limit` confere o teto aqui —
  /// desarquivar é um dos dois caminhos que consomem vaga.
  Future<void> restoreType(String id) => run(() async {
    await _client.from('activity_type').update({'archived_at': null}).eq('id', id);
  });

  /// Writes only the flag Conta na sequência of the type. The policy
  /// `activity_type_all` lets only the board of the club change it.
  // REQ-082
  Future<void> setTypeCountsForStreak({required String id, required bool value}) => run(() async {
    await _client.from('activity_type').update({'counts_for_streak': value}).eq('id', id);
  });

  // ── Participações ─────────────────────────────────────────────────────────

  Future<List<ActivityModel>> listByYear(String clubId, int year) => run(() async {
    final rows = await _client
        .from('activity')
        .select(_activityColumns)
        .eq('club_id', clubId)
        .eq('lions_year', year)
        .order('date', ascending: false);
    return rows.map(ActivityModel.fromJson).toList();
  });

  Future<ActivityModel> byId(String id) => run(() async {
    final row = await _client.from('activity').select(_activityColumns).eq('id', id).single();
    return ActivityModel.fromJson(row);
  });

  Future<ActivityModel> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    DateTime? endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) => run(() async {
    final row = await _client
        .from('activity')
        .insert({
          'club_id': clubId,
          'activity_type_id': activityTypeId,
          'name': name,
          'date': _asDate(date),
          // REQ-051: without an end date the activity lasts one day; update always sends
          // end_date because the database keeps the old value when the key is missing.
          'end_date': _asDate(endDate ?? date),
          'points': points,
          'note': note,
          'global_cause_id': globalCauseId,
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
    DateTime? endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) => run(() async {
    final row = await _client
        .from('activity')
        // As duas chaves opcionais entram mesmo nulas, pelo mesmo motivo do
        // `updateType`: chave ausente é "não mexa", não "apague".
        .update({
          'activity_type_id': activityTypeId,
          'name': name,
          'date': _asDate(date),
          // REQ-051: without an end date the activity lasts one day; update always sends
          // end_date because the database keeps the old value when the key is missing.
          'end_date': _asDate(endDate ?? date),
          'points': points,
          'note': note,
          'global_cause_id': globalCauseId,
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

  // REQ-044: only the approved attendances are marked in the board list
  Future<Set<String>> attendanceOf(String activityId) => run(() async {
    return (await _startDayAttendance(activityId)).approvedIds;
  });

  /// Members with an attendance on the start date, which is [startDay] (`yyyy-MM-dd`, null without any such row),
  /// split between the approved ones and the others.
  // REQ-021: the board registers attendance on the start date; other days belong to the member's own marks
  // REQ-044
  Future<({String? startDay, Set<String> approvedIds, Set<String> otherIds})> _startDayAttendance(
    String activityId,
  ) async {
    final rows = await _client
        .from('attendance')
        .select('member_id, day, status, activity:activity_id(date)')
        .eq('activity_id', activityId);

    String? startDay;
    final approvedIds = <String>{};
    final otherIds = <String>{};
    for (final row in rows) {
      final activity = row['activity'] as Map<String, dynamic>?;
      if (activity == null || row['day'] != activity['date']) continue;
      startDay = row['day'] as String;
      final status = AttendanceStatus.fromApi(row['status'] as String);
      (status == AttendanceStatus.approved ? approvedIds : otherIds).add(row['member_id'] as String);
    }
    return (startDay: startDay, approvedIds: approvedIds, otherIds: otherIds);
  }

  /// Grava a presença da participação inteira.
  ///
  /// Remove quem foi desmarcado e insere quem foi marcado. Não apaga tudo para
  /// reinserir: isso trocaria o autor e a data de lançamentos que não mudaram,
  /// e o histórico precisa distinguir o registro original da correção.
  Future<void> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) => run(() async {
    final (:startDay, :approvedIds, :otherIds) = await _startDayAttendance(activityId);
    // REQ-044: an attendance that is not approved is neither removed nor inserted again
    // REQ-045
    final toAdd = BoardAttendanceLaunch.newAttendanceIds(
      presentMemberIds: presentMemberIds,
      withAttendanceIds: approvedIds.union(otherIds),
    );
    final toRemove = approvedIds.difference(presentMemberIds);

    if (toRemove.isNotEmpty) {
      // REQ-021: never removes the attendance of another day
      await _client
          .from('attendance')
          .delete()
          .eq('activity_id', activityId)
          .eq('day', startDay!)
          .inFilter('member_id', toRemove.toList());
    }

    if (toAdd.isNotEmpty) {
      // REQ-042: the board's attendance is saved without status; the database stores it as approved
      // REQ-045: an attendance created since the reading above is kept as it is, without error
      await _client
          .from('attendance')
          .upsert(
            [
              for (final memberId in toAdd)
                {
                  'club_id': clubId,
                  'activity_id': activityId,
                  'member_id': memberId,
                  'created_by': _userId,
                },
            ],
            onConflict: attendanceUniqueColumns,
            ignoreDuplicates: true,
          );
    }
  });

  /// Presentes por participação, para a exportação em planilha.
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
        .eq('club_id', clubId)
        // REQ-031
        .eq('status', AttendanceStatus.approved.apiValue);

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

  // ── Causas globais ────────────────────────────────────────────────────────

  /// As causas ainda oferecidas, em ordem alfabética.
  ///
  /// **Sem `club_id`:** a tabela é global, e um filtro por clube aqui não
  /// devolveria nada. É a única leitura deste arquivo que não é por clube, e a
  /// RLS dela também é a única fora do molde (leitura para todos, escrita só do
  /// administrador da plataforma).
  ///
  /// A ordenação é do Postgres, e não do Dart, porque a lista é curta e fixa:
  /// oito nomes, sem acento que a colação `pt_BR` do banco trate diferente do
  /// `compareTo` do Dart. Onde a ordem precisa valer sobre nome escrito pelo
  /// clube — o catálogo de tipos —, ela é feita no domínio.
  Future<List<GlobalCauseModel>> listGlobalCauses() => run(() async {
    final rows = await _client
        .from('global_cause')
        .select('id, name, archived_at')
        .isFilter('archived_at', null)
        .order('name');
    return rows.map(GlobalCauseModel.fromJson).toList();
  });

  /// O Postgres guarda `date` sem hora; enviar o ISO completo faria o fuso
  /// mover a data de uma participação lançada à noite.
  String _asDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
