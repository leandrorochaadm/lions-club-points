import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/screen_guard.dart';

ProviderContainer _container() {
  final container = memberPollContainer(FakeMemberActivityRepository()..activities = [dinnerWithPoll]);
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(memberActivitiesProvider, (_, _) {});
  container.listen(myMemberAccessProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('poll answer screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const ActivityPollAnswerPage(activityId: 'a-dinner'),
      container: _container,
    );
  });
}
