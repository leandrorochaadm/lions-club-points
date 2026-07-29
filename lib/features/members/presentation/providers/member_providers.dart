import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/repositories/member_repository_impl.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/domain/usecases/parse_member_list.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'member_providers.g.dart';

@Riverpod(keepAlive: true)
MemberRemoteDataSource memberRemoteDataSource(Ref ref) =>
    MemberRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MemberRepository memberRepository(Ref ref) =>
    MemberRepositoryImpl(ref.watch(memberRemoteDataSourceProvider));

@riverpod
ParseMemberList parseMemberList(Ref ref) => const ParseMemberList();

/// Todos os associados do clube, ativos e fora da disputa.
@riverpod
Future<List<Member>> clubMembers(Ref ref, String clubId) =>
    ref.watch(memberRepositoryProvider).list(clubId).unwrap();

/// Só quem está na disputa — a lista usada para marcar presença e para lançar
/// pontos avulsos.
@riverpod
Future<List<Member>> activeMembers(Ref ref, String clubId) async {
  final members = await ref.watch(clubMembersProvider(clubId).future);
  return members.where((member) => member.active).toList();
}
