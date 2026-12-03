import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_decision_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_decision_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/approve_membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/reject_membership_request.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'membership_decision_providers.g.dart';

@Riverpod(keepAlive: true)
MembershipDecisionRemoteDataSource membershipDecisionRemoteDataSource(Ref ref) =>
    MembershipDecisionRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MembershipDecisionRepository membershipDecisionRepository(Ref ref) =>
    MembershipDecisionRepositoryImpl(ref.watch(membershipDecisionRemoteDataSourceProvider));

@riverpod
Future<List<MembershipRequest>> pendingMembershipRequests(Ref ref) =>
    ref.watch(membershipDecisionRepositoryProvider).pending().unwrap();

@riverpod
ApproveMembershipRequest approveMembershipRequest(Ref ref) =>
    ApproveMembershipRequest(ref.watch(membershipDecisionRepositoryProvider));

@riverpod
RejectMembershipRequest rejectMembershipRequest(Ref ref) =>
    RejectMembershipRequest(ref.watch(membershipDecisionRepositoryProvider));
