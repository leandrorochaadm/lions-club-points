import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/datasources/pocketbase_member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/repositories/member_repository_impl.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/domain/usecases/manage_members.dart';
import 'package:lions_club_points/features/members/domain/usecases/parse_member_list.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'member_providers.g.dart';

@Riverpod(keepAlive: true)
// O cliente é resolvido no primeiro pedido: montar o grafo não pode exigir o servidor.
MemberRemoteDataSource memberRemoteDataSource(Ref ref) =>
    PocketBaseMemberRemoteDataSource(() => ref.read(pocketBaseProvider));

@Riverpod(keepAlive: true)
MemberRepository memberRepository(Ref ref) => MemberRepositoryImpl(ref.watch(memberRemoteDataSourceProvider));

@riverpod
ManageMembers manageMembers(Ref ref) {
  final now = ref.watch(nowProvider);
  return ManageMembers(
    ref.watch(memberRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
    now: () => now,
  );
}

@riverpod
ParseMemberList parseMemberList(Ref ref) => const ParseMemberList();

/// Todos os associados do clube, ativos e fora da disputa.
@riverpod
Future<List<Member>> clubMembers(Ref ref, String clubId) => ref.watch(memberRepositoryProvider).list(clubId).unwrap();

/// Só quem está na disputa — a lista usada para marcar presença e para lançar
/// participação.
@riverpod
Future<List<Member>> activeMembers(Ref ref, String clubId) async {
  final members = await ref.watch(clubMembersProvider(clubId).future);
  return members.where((member) => member.active).toList();
}
