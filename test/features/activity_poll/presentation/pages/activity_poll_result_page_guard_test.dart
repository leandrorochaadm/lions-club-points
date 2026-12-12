import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../../helpers/poll_response_fakes.dart';
import '../../../../helpers/poll_result_fakes.dart';
import '../../../../helpers/screen_guard.dart';

/// A long enough list to scroll with 200% text, with members who answered and members still missing.
final _entries = [
  for (var index = 1; index <= 12; index++)
    PollResultEntry(
      memberId: 'm$index',
      fullName: 'Associado de nome bem comprido $index',
      response: index.isEven
          ? PollResponse(memberId: 'm$index', choices: {dinnerDay: PollChoice.going}, guestCount: index % 3)
          : null,
      whatsApp: index % 3 == 0 ? '69999990001' : null,
    ),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      pollResultRepositoryProvider.overrideWithValue(
        FakePollResultRepository()..ofActivityResult = Result.success(_entries),
      ),
      activityByIdProvider('a1').overrideWith((ref) => Future.value(dinnerActivity())),
      urlOpenerProvider.overrideWithValue((url) async => true),
      nowProvider.overrideWithValue(beforeDinnerDeadline),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(activityByIdProvider('a1'), (_, _) {});
  container.listen(pollResultProvider('a1'), (_, _) {});
  return container;
}

void main() {
  testWidgets('poll result screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const ActivityPollResultPage(activityId: 'a1'),
      container: _container,
    );
  });
}
