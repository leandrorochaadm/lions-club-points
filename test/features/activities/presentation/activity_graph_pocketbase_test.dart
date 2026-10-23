import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/data/datasources/pocketbase_activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  test('graph builds on PocketBase without reading the client', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
    addTearDown(container.dispose);

    expect(container.read(activityRemoteDataSourceProvider), isA<PocketBaseActivityRemoteDataSource>());
    expect(container.read(attendanceRepositoryProvider), isNotNull);
    expect(container.read(activityRepositoryProvider), isNotNull);
  });

  test('attendance repository reads attendance records from PocketBase', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          {
            'id': 'r1',
            'collectionId': 'pbc_attendance',
            'collectionName': 'attendance',
            'created': '2027-01-01 10:00:00.000Z',
            'updated': '2027-01-01 10:00:00.000Z',
            'activity': 'a1',
            'member': 'm1',
          },
        ]),
      ),
    );
    final container = ProviderContainer(overrides: [pocketBaseProvider.overrideWithValue(fake.client)]);
    addTearDown(container.dispose);

    final result = await container.read(attendanceRepositoryProvider).attendancesOfYear('c1', const LionsYear(2026));

    expect(fake.lastCall.uri.path, '/api/collections/attendance/records');
    expect(result.valueOrNull!.single.memberId, 'm1');
  });
}
