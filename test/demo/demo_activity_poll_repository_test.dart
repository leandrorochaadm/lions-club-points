import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';

void main() {
  late DemoStore store;
  late ActivityPollRepository repository;

  setUp(() {
    store = DemoStore.seed(DateTime(2026, 12, 4));
    repository = DemoActivityPollRepository(store);
  });

  Future<Result<ActivityPoll>> create(String activityId) =>
      repository.create(clubId: store.club.id, activityId: activityId, deadline: DateTime.utc(2026, 12, 19, 22));

  // REQ-058: the demo repository stores 1 poll with its deadline
  test('should store one poll', () async {
    final result = await create('a1');

    final poll = (result as Success<ActivityPoll>).value;
    expect(poll.id, startsWith('poll-'));
    expect(poll.activityId, 'a1');
    expect(poll.deadline, DateTime.utc(2026, 12, 19, 22));
    expect(store.activityPolls, [poll]);
  });

  // REQ-058: an activity has a single poll
  test('should refuse a second poll of the same activity', () async {
    await create('a1');

    final second = await create('a1');

    expect(second.failureOrNull, isA<Duplicate>());
    expect(second.failureOrNull!.message, 'Este dado já está cadastrado.');
    expect(store.activityPolls, hasLength(1));
  });

  // REQ-058: each activity gets its own poll
  test('should give different ids to polls of different activities', () async {
    await create('a1');
    await create('a2');

    expect(store.activityPolls.map((poll) => poll.id).toSet(), hasLength(2));
  });

  // REQ-059: the poll of an activity is read; an activity without one answers nothing
  test('should read the poll of the activity', () async {
    await create('a1');

    expect((await repository.ofActivity('a1')).valueOrNull, store.activityPolls.single);
    expect(await repository.ofActivity('a2'), const Success<ActivityPoll?>(null));
  });

  // REQ-059: restarting stores the new deadline in the same poll
  test('should replace the deadline of the poll', () async {
    await create('a1');
    await create('a2');
    final before = store.activityPolls.firstWhere((poll) => poll.activityId == 'a1');
    final deadline = DateTime.utc(2026, 12, 26, 22);

    final result = await repository.restart(activityId: 'a1', deadline: deadline.toLocal());

    final restarted = ActivityPoll(id: before.id, activityId: 'a1', deadline: deadline);
    expect(result, Success(restarted));
    expect(store.activityPolls, hasLength(2));
    expect((await repository.ofActivity('a1')).valueOrNull, restarted);
    expect((await repository.ofActivity('a2')).valueOrNull!.deadline, DateTime.utc(2026, 12, 19, 22));
  });

  // REQ-059: restarting an activity without a poll is refused and creates nothing
  test('should refuse to restart an activity without a poll', () async {
    final result = await repository.restart(activityId: 'a1', deadline: DateTime.utc(2026, 12, 26, 22));

    expect(result.failureOrNull, isA<PermissionDenied>());
    expect(store.activityPolls, isEmpty);
  });
}
