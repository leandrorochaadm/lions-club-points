import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Legado da migração: mantido para o teste antigo, apagado no passo 27.
/// Nada em produção usa esta classe.
class SupabaseMemberRemoteDataSource with RemoteDataSource implements MemberRemoteDataSource {
  const SupabaseMemberRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const String _columns = 'id, club_id, first_name, last_name, active';

  @override
  Future<List<MemberModel>> list(String clubId) => run(() async {
    final rows = await _client
        .from('member')
        .select(_columns)
        .eq('club_id', clubId)
        .order('first_name')
        .order('last_name');
    return rows.map(MemberModel.fromJson).toList();
  });

  @override
  Future<MemberModel> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) => run(() async {
    final row = await _client
        .from('member')
        .insert({
          'club_id': clubId,
          'first_name': firstName,
          'last_name': lastName,
        })
        .select(_columns)
        .single();
    return MemberModel.fromJson(row);
  });

  /// Cadastra a lista colada numa única chamada.
  ///
  /// `ignoreDuplicates` evita que um nome já cadastrado derrube a colagem
  /// inteira: o secretário cola a lista do clube, e parte dela pode já existir.
  @override
  Future<List<MemberModel>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) => run(() async {
    final rows = await _client
        .from('member')
        .upsert(
          [
            for (final name in names)
              {
                'club_id': clubId,
                'first_name': name.firstName,
                'last_name': name.lastName,
              },
          ],
          onConflict: 'club_id, first_name, last_name',
          ignoreDuplicates: true,
        )
        .select(_columns);
    return rows.map(MemberModel.fromJson).toList();
  });

  @override
  Future<MemberModel> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) => run(() async {
    final row = await _client
        .from('member')
        .update({'first_name': firstName, 'last_name': lastName})
        .eq('id', memberId)
        .select(_columns)
        .single();
    return MemberModel.fromJson(row);
  });

  @override
  Future<void> setActive({required String memberId, required bool active}) => run(() async {
    await _client.from('member').update({'active': active}).eq('id', memberId);
  });
}
