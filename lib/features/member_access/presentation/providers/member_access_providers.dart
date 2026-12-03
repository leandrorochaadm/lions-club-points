import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_repository_impl.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'member_access_providers.g.dart';

@Riverpod(keepAlive: true)
MemberAccessRemoteDataSource memberAccessRemoteDataSource(Ref ref) =>
    MemberAccessRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MemberAccessRepository memberAccessRepository(Ref ref) =>
    MemberAccessRepositoryImpl(ref.watch(memberAccessRemoteDataSourceProvider));

// REQ-001
@riverpod
Future<MemberAccess?> myMemberAccess(Ref ref) => ref.watch(memberAccessRepositoryProvider).mine().unwrap();
