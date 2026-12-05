import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

void main() {
  late DemoStore store;
  late PollResultRepository repository;

  setUp(() {
    store = DemoStore.seed(DateTime(2026, 12, 4));
    repository = DemoPollResultRepository(store);
  });

  // REQ-067: the demo result has 1 row per active member of the club, and nobody has answered yet
  test('should list every active member without response', () async {
    final result = await repository.ofActivity(store.activities.first.id);

    final entries = (result as Success<List<PollResultEntry>>).value;
    final active = store.members.where((member) => member.active);
    expect(entries.map((entry) => entry.memberId), unorderedEquals(active.map((member) => member.id)));
    expect(entries.map((entry) => entry.fullName), unorderedEquals(active.map((member) => member.fullName)));
    expect(entries.every((entry) => entry.response == null), isTrue);
  });

  // REQ-067: an inactive member is not in the result
  test('should leave inactive members out', () async {
    final inactive = store.members.where((member) => !member.active).map((member) => member.id);
    expect(inactive, isNotEmpty);

    final entries = (await repository.ofActivity(store.activities.first.id) as Success<List<PollResultEntry>>).value;

    for (final id in inactive) {
      expect(entries.map((entry) => entry.memberId), isNot(contains(id)));
    }
  });

  Future<List<PollResultEntry>> entriesOf(String activityId) async =>
      (await repository.ofActivity(activityId) as Success<List<PollResultEntry>>).value;

  // REQ-069: the board marks "Vou" for a member, with 1 guest: the result shows the answer of that member
  test('should keep the answer the board marked', () async {
    final activity = store.activities.first;
    final member = store.members.firstWhere((member) => member.active);
    final choices = {for (final day in activity.days) day: PollChoice.going};

    final result = await repository.mark(activityId: activity.id, memberId: member.id, choices: choices, guestCount: 1);

    expect(result, const Success<PollAnswerError?>(null));
    final entries = await entriesOf(activity.id);
    final marked = entries.singleWhere((entry) => entry.memberId == member.id);
    expect(marked.response, PollResponse(memberId: member.id, choices: choices, guestCount: 1));
    expect(entries.where((entry) => entry.response == null), hasLength(entries.length - 1));
  });

  // REQ-069: marking again replaces the answer: the board changes the member to "Não vou"
  test('should replace the answer when the board marks again', () async {
    final activity = store.activities.first;
    final member = store.members.firstWhere((member) => member.active);
    final going = {for (final day in activity.days) day: PollChoice.going};
    final notGoing = {for (final day in activity.days) day: PollChoice.notGoing};

    await repository.mark(activityId: activity.id, memberId: member.id, choices: going, guestCount: 2);
    await repository.mark(activityId: activity.id, memberId: member.id, choices: notGoing, guestCount: 0);

    final marked = (await entriesOf(activity.id)).singleWhere((entry) => entry.memberId == member.id);
    expect(marked.response, PollResponse(memberId: member.id, choices: notGoing, guestCount: 0));
  });

  // REQ-069: an answer marked on one activity does not show up on another
  test('should keep the answer only on its activity', () async {
    expect(store.activities.length, greaterThan(1));
    final activity = store.activities.first;
    final other = store.activities[1];
    final member = store.members.firstWhere((member) => member.active);

    await repository.mark(
      activityId: activity.id,
      memberId: member.id,
      choices: {for (final day in activity.days) day: PollChoice.going},
      guestCount: 0,
    );

    expect((await entriesOf(other.id)).every((entry) => entry.response == null), isTrue);
  });
}
