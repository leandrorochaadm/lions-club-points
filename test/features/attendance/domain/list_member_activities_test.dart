import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_member_activities.dart';

import '../../../helpers/member_activity_fakes.dart';

void main() {
  final meeting = MemberActivity(
    activity: Activity(
      id: 'act-1',
      clubId: '',
      activityTypeId: '',
      typeName: 'Reunião',
      name: 'Reunião de 5 de agosto',
      startDate: DateTime(2026, 8, 5),
      endDate: DateTime(2026, 8, 5),
      points: 10,
    ),
  );

  group('ListMemberActivities', () {
    // REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
    test('should return the activities of the club when the repository succeeds', () async {
      final repository = FakeMemberActivityRepository()..activities = [meeting];

      final result = await ListMemberActivities(repository)();

      final activities = result.valueOrNull!;
      expect(activities, hasLength(1));
      expect(activities.single.activity.name, 'Reunião de 5 de agosto');
      expect(activities.single.activity.startDate, DateTime(2026, 8, 5));
      expect(repository.calls, 1);
    });

    // REQ-018: a club with no activities gives João an empty list, as a success
    test('should return an empty list when the club has no activities', () async {
      final result = await ListMemberActivities(FakeMemberActivityRepository())();

      expect(result.valueOrNull, isEmpty);
    });

    // REQ-018: when the list cannot be read the failure is passed on, never turned into an empty list
    test('should pass the failure on when the repository fails', () async {
      final repository = FakeMemberActivityRepository()..result = const Result.failure(NetworkFailure());

      final result = await ListMemberActivities(repository)();

      expect(result.valueOrNull, isNull);
      expect(result, const Result<List<MemberActivity>>.failure(NetworkFailure()));
    });
  });
}
