import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import 'member_access_fakes.dart';
import 'member_activity_fakes.dart';
import 'member_attendance_fakes.dart';
import 'poll_response_fakes.dart' show FakePollResponseRepository;

/// 10h00 of 02/12/2026 on the São Paulo clock.
final pollNow = ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 2, 10));

final dinnerDay = DateTime(2026, 12, 20);

/// 19/12 at 18h00 on the São Paulo clock.
final dinnerDeadline = ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 19, 18));

final dinnerPoll = ActivityPoll(id: 'p1', activityId: 'a-dinner', deadline: dinnerDeadline);

MemberActivity _item(String id, String name, String typeName, {ActivityPoll? poll}) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: typeName,
    name: name,
    startDate: dinnerDay,
    endDate: dinnerDay,
    points: 10,
  ),
  poll: poll,
);

final dinnerWithPoll = _item('a-dinner', 'Jantar de confraternização', 'Confraternização', poll: dinnerPoll);

final meetingWithoutPoll = _item('a-meeting', 'Reunião de 20 de dezembro', 'Reunião');

MemberAccess memberAccessIn(ClubTimeZone timeZone) => MemberAccess(
  id: 'access-1',
  clubId: 'club-modelo',
  memberId: 'mem-1',
  whatsApp: '69999990001',
  createdAt: DateTime.utc(2026, 7),
  timeZone: timeZone,
);

ProviderContainer memberPollContainer(
  FakeMemberActivityRepository activities, {
  FakeMemberAttendanceRepository? attendances,
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
  FakePollResponseRepository? responses,
  DateTime? now,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberActivityRepositoryProvider.overrideWithValue(activities),
    memberAttendanceRepositoryProvider.overrideWithValue(attendances ?? FakeMemberAttendanceRepository()),
    nowProvider.overrideWithValue(now ?? pollNow),
    pollResponseRepositoryProvider.overrideWithValue(responses ?? FakePollResponseRepository()),
    memberAccessRepositoryProvider.overrideWithValue(
      FakeMemberAccessRepository()..mineResult = Result.success(memberAccessIn(timeZone)),
    ),
  ],
);
