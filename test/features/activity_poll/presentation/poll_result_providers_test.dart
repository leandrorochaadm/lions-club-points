import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_result_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/get_poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/poll_response_fakes.dart';
import '../../../helpers/poll_result_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('poll result providers', () {
    late FakePollResultRepository results;
    late ProviderContainer container;

    setUp(() {
      results = FakePollResultRepository();
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          pollResultRepositoryProvider.overrideWithValue(results),
          activityByIdProvider('a1').overrideWith((ref) async => dinnerActivity()),
        ],
      );
      addTearDown(container.dispose);
    });

    Future<PollResult> readResult() {
      // Keeps the auto-disposed provider alive while it loads.
      container.listen(pollResultProvider('a1'), (_, _) {});
      return container.read(pollResultProvider('a1').future);
    }

    // REQ-067: the result is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final wired = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(wired.dispose);

      expect(wired.read(pollResultRepositoryProvider), isA<PollResultRepositoryImpl>());
      expect(wired.read(getPollResultProvider), isA<GetPollResult>());
    });

    // REQ-067: dinner of 12/20, João is going and takes 2, Maria is not going: Total of people 3
    test('should build the result of the activity', () async {
      final joao = PollResultEntry(
        memberId: 'joao',
        fullName: 'João Silva',
        response: PollResponse(memberId: 'joao', choices: {dinnerDay: PollChoice.going}, guestCount: 2),
      );
      final maria = PollResultEntry(
        memberId: 'maria',
        fullName: 'Maria Souza',
        response: PollResponse(memberId: 'maria', choices: {dinnerDay: PollChoice.notGoing}, guestCount: 0),
      );
      results.ofActivityResult = Result<List<PollResultEntry>>.success([joao, maria]);

      final result = await readResult();

      expect(results.lookedUp, ['a1']);
      expect(result.days, [dinnerDay]);
      expect(result.totalPeople, 3);
      expect(result.goingOn(dinnerDay), [joao]);
      expect(result.notGoingOn(dinnerDay), [maria]);
    });

    // REQ-067: a refused read becomes an error of the screen state
    test('should expose a failure as an error', () async {
      results.ofActivityResult = const Result<List<PollResultEntry>>.failure(PermissionDenied());

      await expectLater(readResult(), throwsA(anything));
      expect(container.read(pollResultProvider('a1')).error, isA<PermissionDenied>());
    });
  });
}
