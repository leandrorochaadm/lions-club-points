import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/answer_activity_poll.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';

import '../../../helpers/member_attendance_fakes.dart';
import '../../../helpers/poll_response_fakes.dart';

const _accepted = Success<PollAnswerError?>(null);

void main() {
  late FakePollResponseRepository responses;
  late FakeMemberAttendanceRepository attendances;
  late AnswerActivityPoll answerActivityPoll;
  late MarkAttendance markAttendance;

  setUp(() {
    responses = FakePollResponseRepository();
    attendances = FakeMemberAttendanceRepository();
    answerActivityPoll = AnswerActivityPoll(responses);
    markAttendance = MarkAttendance(attendances);
  });

  Future<Result<PollAnswerError?>> answerGoing() => answerActivityPoll(
    activity: dinnerActivity(),
    poll: dinnerPoll,
    choices: {dinnerDay: PollChoice.going},
    guestCount: 0,
    now: beforeDinnerDeadline,
  );

  group('"Vou" is not attendance', () {
    // REQ-065: João answered "Vou" and marks attendance on 20/12: 1 pending attendance
    test('should mark 1 attendance only when João marks it on the day after answering going', () async {
      expect(await answerGoing(), _accepted);
      expect(responses.answered, hasLength(1));
      expect(attendances.calls, 0);
      expect(attendances.marked, isEmpty);

      final result = await markAttendance(
        activity: MemberActivity(activity: dinnerActivity(), poll: dinnerPoll),
        day: dinnerDay,
        today: dinnerDay,
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(attendances.calls, 1);
      expect(attendances.marked, [(activityId: 'a1', day: dinnerDay)]);
    });

    // REQ-065: Pedro answered "Vou" and neither went nor marked attendance: 0 attendances, 0 points
    test('should create no attendance when Pedro only answers going', () async {
      expect(await answerGoing(), _accepted);

      expect(responses.answered.single.choices, {dinnerDay: PollChoice.going});
      expect(attendances.calls, 0);
      expect(attendances.marked, isEmpty);
    });
  });
}
