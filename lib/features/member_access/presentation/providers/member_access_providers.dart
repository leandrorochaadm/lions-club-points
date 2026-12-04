import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_deletion_repository_impl.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_repository_impl.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_whatsapp_repository_impl.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_deletion_repository.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_repository.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_whatsapp_repository.dart';
import 'package:lions_club_points/features/member_access/domain/usecases/delete_my_member_access.dart';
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

@Riverpod(keepAlive: true)
MemberAccessDeletionRepository memberAccessDeletionRepository(Ref ref) =>
    MemberAccessDeletionRepositoryImpl(ref.watch(memberAccessRemoteDataSourceProvider));

// REQ-033
@riverpod
DeleteMyMemberAccess deleteMyMemberAccess(Ref ref) =>
    DeleteMyMemberAccess(ref.watch(memberAccessDeletionRepositoryProvider));

@Riverpod(keepAlive: true)
MemberWhatsAppRepository memberWhatsAppRepository(Ref ref) =>
    MemberWhatsAppRepositoryImpl(ref.watch(memberAccessRemoteDataSourceProvider));

// REQ-041
@riverpod
Future<String?> memberWhatsApp(Ref ref, String memberId) =>
    ref.watch(memberWhatsAppRepositoryProvider).ofMember(memberId).unwrap();
