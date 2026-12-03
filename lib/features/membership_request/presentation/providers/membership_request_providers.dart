import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_request_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_repository.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'membership_request_providers.g.dart';

@Riverpod(keepAlive: true)
MembershipRequestRemoteDataSource membershipRequestRemoteDataSource(Ref ref) =>
    MembershipRequestRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MembershipRequestRepository membershipRequestRepository(Ref ref) =>
    MembershipRequestRepositoryImpl(ref.watch(membershipRequestRemoteDataSourceProvider));

@riverpod
SubmitMembershipRequest submitMembershipRequest(Ref ref) =>
    SubmitMembershipRequest(ref.watch(membershipRequestRepositoryProvider));
