import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_activity_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_activity_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_member_activities.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/member_access_fakes.dart';
import '../../../helpers/member_activity_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('member activity providers', () {
    ProviderContainer containerWith(FakeMemberActivityRepository repository) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [memberActivityRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(memberActivitiesProvider, (_, _) {});
      return container;
    }

    // REQ-018: the member's list is wired from the Supabase client up to the use case
    test('should wire the data source, repository and use case to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(memberActivityRemoteDataSourceProvider), isA<MemberActivityRemoteDataSource>());
      expect(container.read(memberActivityRepositoryProvider), isA<MemberActivityRepositoryImpl>());
      expect(container.read(listMemberActivitiesProvider), isA<ListMemberActivities>());
    });

    // REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
    test('should expose the activities of the member', () async {
      final repository = FakeMemberActivityRepository()
        ..activities = [
          MemberActivity(
            activity: Activity(
              id: 'act-1',
              clubId: '',
              activityTypeId: '',
              typeName: 'Reunião',
              name: 'Reunião de 5 de agosto',
              startDate: DateTime(2026, 8, 5),
              endDate: DateTime(2026, 8, 5),
              points: 10,
            ),
          ),
        ];

      final activities = await containerWith(repository).read(memberActivitiesProvider.future);

      expect(activities, hasLength(1));
      expect(activities.single.activity.startDate, DateTime(2026, 8, 5));
      expect(repository.calls, 1);
    });

    // REQ-018: when the list cannot be read the provider is in error with the failure
    test('should surface the failure', () async {
      final repository = FakeMemberActivityRepository()..result = const Result.failure(NetworkFailure());
      final container = containerWith(repository);

      await expectLater(container.read(memberActivitiesProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(memberActivitiesProvider), isA<AsyncError<List<MemberActivity>>>());
      expect(container.read(memberActivitiesProvider).error, isA<NetworkFailure>());
    });

    // REQ-020: meeting of 08/05, on 09/05 (31 days later): 0 activities of 08/05 in João's list
    test('should leave out the activities whose deadline has passed on the club clock', () async {
      final repository = FakeMemberActivityRepository()
        ..activities = [
          MemberActivity(
            activity: Activity(
              id: 'act-1',
              clubId: '',
              activityTypeId: '',
              typeName: 'Reunião',
              name: 'Reunião de 5 de agosto',
              startDate: DateTime(2026, 8, 5),
              endDate: DateTime(2026, 8, 5),
              points: 10,
            ),
          ),
        ];
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          memberActivityRepositoryProvider.overrideWithValue(repository),
          nowProvider.overrideWithValue(DateTime.utc(2026, 9, 5, 15)),
          // Without a member access the club clock is the São Paulo one.
          memberAccessRepositoryProvider.overrideWithValue(
            FakeMemberAccessRepository()..mineResult = const Result.success(null),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(memberActivitiesProvider, (_, _) {});

      final activities = await container.read(memberActivitiesProvider.future);

      expect(activities, isEmpty);
      expect(repository.calls, 1);
    });
  });
}
