import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_member_activities.dart';

import '../../../helpers/member_activity_fakes.dart';

void main() {
  final campaign = MemberActivity(
    activity: Activity(
      id: 'act-2',
      clubId: '',
      activityTypeId: '',
      typeName: 'Campanha',
      name: 'Campanha do agasalho',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      points: 10,
    ),
  );

  // REQ-021: campaign from 12/20 to 12/22, on 01/22: 0 activities of the campaign in the list
  test('should leave out the campaign on 01/22', () async {
    final repository = FakeMemberActivityRepository()..activities = [campaign];

    final result = await ListMemberActivities(repository)(today: DateTime(2027, 1, 22));

    expect(result.valueOrNull, isEmpty);
  });
}
