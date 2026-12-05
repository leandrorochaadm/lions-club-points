import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_response_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/poll_response_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('poll response providers', () {
    late FakePollResponseRepository responses;
    late ProviderContainer container;

    setUp(() {
      responses = FakePollResponseRepository();
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [pollResponseRepositoryProvider.overrideWithValue(responses)],
      );
      addTearDown(container.dispose);
    });

    Future<PollResponse?> readMine() {
      // Keeps the auto-disposed provider alive while it loads.
      container.listen(myPollResponseProvider('a1'), (_, _) {});
      return container.read(myPollResponseProvider('a1').future);
    }

    // REQ-062: answers are wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final wired = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(wired.dispose);

      expect(wired.read(pollResponseRepositoryProvider), isA<PollResponseRepositoryImpl>());
    });

    // REQ-062: João answers "going" and takes 2 through the graph
    test('should send the answer to the overridden repository', () async {
      final result = await container.read(answerActivityPollProvider)(
        activity: dinnerActivity(),
        poll: dinnerPoll,
        choices: {dinnerDay: PollChoice.going},
        guestCount: 2,
        now: beforeDinnerDeadline,
      );

      expect(result, const Success<PollAnswerError?>(null));
      expect(responses.answered.single.activityId, 'a1');
      expect(responses.answered.single.guestCount, 2);
    });

    // REQ-062: the saved answer of the dinner is read to fill the form
    test('should read my response of the activity', () async {
      final saved = PollResponse(memberId: 'm1', choices: {dinnerDay: PollChoice.going}, guestCount: 2);
      responses.mineResult = Result<PollResponse?>.success(saved);

      expect(await readMine(), saved);
      expect(responses.lookedUp, ['a1']);
    });

    // REQ-062: a failed read becomes an error of the screen state
    test('should expose a failure as an error', () async {
      responses.mineResult = const Result<PollResponse?>.failure(NetworkFailure());

      await expectLater(readMine(), throwsA(anything));
      expect(container.read(myPollResponseProvider('a1')).error, isA<NetworkFailure>());
    });
  });
}
