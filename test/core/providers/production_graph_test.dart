import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/legacy_unavailable.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../helpers/fake_pocketbase.dart';

void main() {
  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        pocketBaseProvider.overrideWithValue(FakePocketBase().client),
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('should build every repository using only PocketBase', () {
    final c = container();
    final reads = <void Function()>[
      () => c.read(authRepositoryProvider),
      () => c.read(memberRepositoryProvider),
      () => c.read(activityRepositoryProvider),
      () => c.read(activityTypeRepositoryProvider),
      () => c.read(attendanceRepositoryProvider),
      () => c.read(globalCauseRepositoryProvider),
      () => c.read(rankingRepositoryProvider),
      () => c.read(publicSnapshotRepositoryProvider),
      () => c.read(rankingSourceRepositoryProvider),
      () => c.read(clubRepositoryProvider),
      () => c.read(clubAccessRepositoryProvider),
      () => c.read(inviteRepositoryProvider),
      () => c.read(accessManagementRepositoryProvider),
      () => c.read(adminRepositoryProvider),
      () => c.read(adminManagementRepositoryProvider),
    ];
    for (final read in reads) {
      expect(read, returnsNormally);
    }
  });

  test('should fail when the legacy client is read', () {
    final c = container();
    expect(
      () => c.read(supabaseClientProvider),
      throwsA(anything),
    );
  });

  test('should throw StateError from legacyUnavailable', () {
    expect(legacyUnavailable, throwsStateError);
  });

  test('should not resolve the lazy legacy client on construction', () {
    expect(
      () => LegacyAdminRemoteDataSource.lazy(
        () => throw TestFailure('resolved'),
      ),
      returnsNormally,
    );
  });
}
