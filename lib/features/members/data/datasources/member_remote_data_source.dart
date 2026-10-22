import 'package:lions_club_points/features/members/data/datasources/supabase_member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Contrato de acesso remoto à lista de associados.
abstract interface class MemberRemoteDataSource {
  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  factory MemberRemoteDataSource(SupabaseClient client) = SupabaseMemberRemoteDataSource;

  Future<List<MemberModel>> list(String clubId);

  Future<MemberModel> add({
    required String clubId,
    required String firstName,
    required String lastName,
  });

  /// Cadastra a lista colada, ignorando os nomes já cadastrados no clube.
  Future<List<MemberModel>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  });

  Future<MemberModel> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  });

  Future<void> setActive({required String memberId, required bool active});
}
