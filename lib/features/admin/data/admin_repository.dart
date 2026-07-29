import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Um clube, como o administrador da plataforma o vê.
class AdminClub {
  const AdminClub({
    required this.id,
    required this.name,
    required this.state,
    required this.memberCount,
    required this.isBlocked,
  });

  final String id;
  final String name;
  final String state;
  final int memberCount;
  final bool isBlocked;
}

/// As três ações excepcionais do administrador da plataforma.
///
/// Nada além disto: o administrador socorre ou contém um clube, e não
/// administra o dia a dia de nenhum. Toda ação daqui fica registrada no
/// histórico, por gatilho no banco.
class AdminRepository with RemoteDataSource {
  const AdminRepository(this._client);

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  /// Clubes da plataforma. Só o administrador enxerga mais de um — a política
  /// de leitura de `club` limita todo o resto ao próprio clube.
  Future<Result<List<AdminClub>>> listClubs() => guard(() async {
    final rows = await run(
      () => _client
          .from('club')
          .select('id, name, state, blocked_at, member(count)')
          .order('name'),
    );

    return rows.map((row) {
      final counts = row['member'] as List<dynamic>?;
      return AdminClub(
        id: row['id'] as String,
        name: row['name'] as String,
        state: row['state'] as String,
        memberCount: counts == null || counts.isEmpty
            ? 0
            : ((counts.first as Map<String, dynamic>)['count'] as num).toInt(),
        isBlocked: row['blocked_at'] != null,
      );
    }).toList();
  });

  /// Bloqueia ou desbloqueia o clube.
  ///
  /// Bloqueado: ninguém lança e o ranking sai do ar. **Nenhum dado é apagado** —
  /// e desbloquear devolve tudo como estava.
  Future<Result<void>> setBlocked({
    required String clubId,
    required bool blocked,
  }) => guard(
    () => run(() async {
      await _client
          .from('club')
          .update({
            'blocked_at': blocked ? DateTime.now().toIso8601String() : null,
          })
          .eq('id', clubId);
    }),
  );

  /// Reabre um ano encerrado.
  ///
  /// Poder sensível: reabrir permite alterar resultado de premiação já
  /// entregue. Por isso é exclusivo do administrador e fica registrado — a data
  /// da reabertura passa a aparecer na faixa do ranking, não só no histórico.
  Future<Result<void>> reopenYear({
    required String clubId,
    required LionsYear year,
  }) => guard(
    () => run(() async {
      await _client
          .from('lions_year_status')
          .update({
            'closed_at': null,
            'reopened_at': DateTime.now().toIso8601String(),
            'reopened_by': _userId,
          })
          .eq('club_id', clubId)
          .eq('lions_year', year.startYear);
    }),
  );

  /// Devolve o acesso a uma pessoa indicada pelo clube, quando as duas o
  /// perderam.
  Future<Result<void>> restoreAccess({
    required String clubId,
    required String role,
    required String memberId,
    required String authUserId,
  }) => guard(
    () => run(() async {
      await _client.from('club_access').upsert({
        'club_id': clubId,
        'role': role,
        'member_id': memberId,
        'auth_user_id': authUserId,
        'created_by': _userId,
      }, onConflict: 'club_id, role');
    }),
  );
}
