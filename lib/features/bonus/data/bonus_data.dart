import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para motivos e lançamentos avulsos.
class BonusRemoteDataSource with RemoteDataSource {
  const BonusRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _reasonColumns =
      'id, club_id, name, default_points, archived_at';

  static const String _entryColumns =
      'id, club_id, bonus_reason_id, member_id, date, points, note, '
      'created_at, bonus_reason:bonus_reason_id(name), '
      'member:member_id(first_name, last_name)';

  String? get _userId => _client.auth.currentUser?.id;

  Future<List<Map<String, dynamic>>> listReasons(
    String clubId, {
    required bool onlyOffered,
  }) => run(() async {
    var query = _client
        .from('bonus_reason')
        .select(_reasonColumns)
        .eq('club_id', clubId);
    if (onlyOffered) query = query.isFilter('archived_at', null);
    return query.order('name');
  });

  Future<Map<String, dynamic>> createReason({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) => run(
    () => _client
        .from('bonus_reason')
        .insert({
          'club_id': clubId,
          'name': name,
          'default_points': defaultPoints,
        })
        .select(_reasonColumns)
        .single(),
  );

  Future<Map<String, dynamic>> updateReason({
    required String id,
    required String name,
    required int defaultPoints,
  }) => run(
    () => _client
        .from('bonus_reason')
        .update({'name': name, 'default_points': defaultPoints})
        .eq('id', id)
        .select(_reasonColumns)
        .single(),
  );

  Future<void> archiveReason(String id) => run(() async {
    await _client
        .from('bonus_reason')
        .update({'archived_at': DateTime.now().toIso8601String()})
        .eq('id', id);
  });

  Future<List<Map<String, dynamic>>> listEntries(String clubId, int year) =>
      run(
        () => _client
            .from('bonus_entry')
            .select(_entryColumns)
            .eq('club_id', clubId)
            .eq('lions_year', year)
            .order('date', ascending: false),
      );

  /// Cria um lançamento por associado escolhido.
  ///
  /// O valor é lido do motivo aqui, no momento do lançamento, e gravado em cada
  /// linha: alterar o valor padrão depois não pode reescrever o passado.
  Future<void> createEntries(BonusEntryDraft draft) => run(() async {
    final reason = await _client
        .from('bonus_reason')
        .select('default_points')
        .eq('id', draft.bonusReasonId)
        .single();
    final points = (reason['default_points'] as num).toInt();

    await _client.from('bonus_entry').insert([
      for (final memberId in draft.memberIds)
        {
          'club_id': draft.clubId,
          'bonus_reason_id': draft.bonusReasonId,
          'member_id': memberId,
          'date': _asDate(draft.date),
          'points': points,
          'note': draft.note,
          'created_by': _userId,
        },
    ]);
  });

  String _asDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class BonusReasonRepositoryImpl implements BonusReasonRepository {
  const BonusReasonRepositoryImpl(this._remote);

  final BonusRemoteDataSource _remote;

  static Failure _duplicateName(String? field) =>
      const Duplicate('Já existe um motivo com este nome.', field: 'name');

  @override
  Future<Result<List<BonusReason>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => guard(
    () async => (await _remote.listReasons(
      clubId,
      onlyOffered: onlyOffered,
    )).map(_toReason).toList(),
  );

  @override
  Future<Result<BonusReason>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) => guard(
    () async => _toReason(
      await _remote.createReason(
        clubId: clubId,
        name: name,
        defaultPoints: defaultPoints,
      ),
    ),
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<BonusReason>> update({
    required String id,
    required String name,
    required int defaultPoints,
  }) => guard(
    () async => _toReason(
      await _remote.updateReason(
        id: id,
        name: name,
        defaultPoints: defaultPoints,
      ),
    ),
    notFoundLabel: 'este motivo',
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<void>> archive(String id) =>
      guard(() => _remote.archiveReason(id), notFoundLabel: 'este motivo');

  BonusReason _toReason(Map<String, dynamic> row) => BonusReason(
    id: row['id'] as String,
    clubId: row['club_id'] as String,
    name: row['name'] as String,
    defaultPoints: (row['default_points'] as num).toInt(),
    archivedAt: row['archived_at'] == null
        ? null
        : DateTime.parse(row['archived_at'] as String),
  );
}

class BonusEntryRepositoryImpl implements BonusEntryRepository {
  const BonusEntryRepositoryImpl(this._remote);

  final BonusRemoteDataSource _remote;

  @override
  Future<Result<List<BonusEntry>>> listByYear(String clubId, LionsYear year) =>
      guard(
        () async => (await _remote.listEntries(
          clubId,
          year.startYear,
        )).map(_toEntry).toList(),
      );

  @override
  Future<Result<void>> create(BonusEntryDraft draft) => guard(
    () => _remote.createEntries(draft),
    year: LionsYear.fromDate(draft.date).label,
  );

  BonusEntry _toEntry(Map<String, dynamic> row) {
    final reason = row['bonus_reason'] as Map<String, dynamic>?;
    final member = row['member'] as Map<String, dynamic>?;
    return BonusEntry(
      id: row['id'] as String,
      clubId: row['club_id'] as String,
      bonusReasonId: row['bonus_reason_id'] as String,
      reasonName: (reason?['name'] as String?) ?? '',
      memberId: row['member_id'] as String,
      memberName: member == null
          ? ''
          : '${member['first_name']} ${member['last_name']}',
      date: DateTime.parse(row['date'] as String),
      points: (row['points'] as num).toInt(),
      note: row['note'] as String,
      createdAt: row['created_at'] == null
          ? null
          : DateTime.parse(row['created_at'] as String),
    );
  }
}
