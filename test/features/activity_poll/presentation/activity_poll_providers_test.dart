import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/activity_poll_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/activity_poll_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _MockSaveActivity extends Mock implements SaveActivity {}

ActivityDraft _draft() => ActivityDraft(
  clubId: 'club-modelo',
  activityTypeId: 't1',
  name: 'Jantar',
  startDate: DateTime(2026, 12, 20),
  endDate: DateTime(2026, 12, 20),
  points: 10,
  participantIds: const {},
);

void main() {
  setUpAll(() => registerFallbackValue(_draft()));

  group('activity poll providers', () {
    // REQ-058: storing a poll is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(activityPollRepositoryProvider), isA<ActivityPollRepositoryImpl>());
    });

    // REQ-058: the use case saves the activity and the poll through the graph
    test('should use the overridden dependencies in the use case', () async {
      final saveActivity = _MockSaveActivity();
      when(() => saveActivity(any())).thenAnswer((_) async => const Result.success('a1'));
      final polls = FakeActivityPollRepository();
      final container = ProviderContainer(
        overrides: [
          saveActivityProvider.overrideWithValue(saveActivity),
          activityPollRepositoryProvider.overrideWithValue(polls),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(saveActivityWithPollProvider)(
        _draft(),
        hasPoll: true,
        deadline: DateTime(2026, 12, 19, 18),
        timeZone: ClubTimeZone.portoVelho,
      );

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      verify(() => saveActivity(any())).called(1);
      expect(polls.created.single.activityId, 'a1');
    });
  });
}
