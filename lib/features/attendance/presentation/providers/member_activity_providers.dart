import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_activity_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_activity_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_activity_repository.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_member_activities.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'member_activity_providers.g.dart';

@Riverpod(keepAlive: true)
MemberActivityRemoteDataSource memberActivityRemoteDataSource(Ref ref) =>
    MemberActivityRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
MemberActivityRepository memberActivityRepository(Ref ref) =>
    MemberActivityRepositoryImpl(ref.watch(memberActivityRemoteDataSourceProvider));

@riverpod
ListMemberActivities listMemberActivities(Ref ref) => ListMemberActivities(ref.watch(memberActivityRepositoryProvider));

// REQ-018
@riverpod
Future<List<MemberActivity>> memberActivities(Ref ref) async =>
    (await ref.watch(listMemberActivitiesProvider)()).unwrap();
