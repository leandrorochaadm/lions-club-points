import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_member_activities.dart';

import '../../../helpers/member_activity_fakes.dart';

final DateTime _dinnerDay = DateTime(2026, 12, 20);

final ActivityPoll _dinnerPoll = ActivityPoll(
  id: 'p1',
  activityId: 'a-dinner',
  deadline: DateTime.utc(2026, 12, 19, 21),
);

MemberActivity _dinner({DateTime? canceledAt, ActivityPoll? poll, String id = 'a-dinner', DateTime? endDate}) =>
    MemberActivity(
      activity: Activity(
        id: id,
        clubId: '',
        activityTypeId: '',
        typeName: 'Confraternização',
        name: 'Jantar de confraternização',
        startDate: _dinnerDay,
        endDate: endDate ?? _dinnerDay,
        points: 10,
        canceledAt: canceledAt,
      ),
      poll: poll,
    );

/// The dinner of 20/12 with a poll, canceled on 15/12.
final MemberActivity _canceledDinner = _dinner(canceledAt: DateTime.utc(2026, 12, 15, 15), poll: _dinnerPoll);

void main() {
  late FakeMemberActivityRepository repository;

  setUp(() => repository = FakeMemberActivityRepository()..activities = [_canceledDinner]);

  group('ListMemberActivities with a canceled activity with a poll', () {
    // REQ-066: João answered "Vou" on the dinner of 12/20, canceled on 12/15, and opens it on 12/16: still listed
    test('should keep the canceled dinner before its day', () async {
      final result = await ListMemberActivities(repository)(today: DateTime(2026, 12, 16));

      expect(result.valueOrNull, [_canceledDinner]);
      expect(result.valueOrNull!.single.activity.isCanceled, isTrue);
      expect(result.valueOrNull!.single.hasPoll, isTrue);
    });

    // REQ-066: the canceled dinner of 12/20 stays in the list until the end of 12/20
    test('should keep the canceled dinner on its day', () async {
      final result = await ListMemberActivities(repository)(today: DateTime(2026, 12, 20, 23, 59));

      expect(result.valueOrNull, [_canceledDinner]);
    });

    // REQ-066: on 12/21: 0 activities of the dinner in the list
    test('should leave out the canceled dinner the day after its start date', () async {
      final result = await ListMemberActivities(repository)(today: DateTime(2026, 12, 21));

      expect(result.valueOrNull, isEmpty);
      expect(repository.calls, 1);
    });

    // REQ-066: a canceled activity of several days with a poll leaves the list after its first day
    test('should leave out a canceled activity of several days after its first day', () async {
      final campaign = _dinner(
        id: 'a-campaign',
        endDate: DateTime(2026, 12, 22),
        canceledAt: DateTime.utc(2026, 12, 15, 15),
        poll: ActivityPoll(id: 'p2', activityId: 'a-campaign', deadline: DateTime.utc(2026, 12, 18, 23)),
      );
      repository.activities = [campaign];

      final onFirstDay = await ListMemberActivities(repository)(today: DateTime(2026, 12, 20));
      final onSecondDay = await ListMemberActivities(repository)(today: DateTime(2026, 12, 21));

      expect(onFirstDay.valueOrNull, [campaign]);
      expect(onSecondDay.valueOrNull, isEmpty);
    });

    // REQ-066: on 12/21, the same dinner with a poll and not canceled stays in the list
    test('should keep the dinner with a poll that is not canceled', () async {
      final dinner = _dinner(poll: _dinnerPoll);
      repository.activities = [dinner, _canceledDinner];

      final result = await ListMemberActivities(repository)(today: DateTime(2026, 12, 21));

      expect(result.valueOrNull, [dinner]);
    });

    // REQ-066: while the club day is unknown the server list is kept as it came
    test('should keep the server list when today is unknown', () async {
      final result = await ListMemberActivities(repository)();

      expect(result.valueOrNull, [_canceledDinner]);
    });
  });
}
