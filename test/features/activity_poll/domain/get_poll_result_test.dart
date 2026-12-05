import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/get_poll_result.dart';

import '../../../helpers/poll_result_fakes.dart';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

Activity _activity({required String id, required DateTime endDate}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: _day20,
  endDate: endDate,
  points: 10,
);

final _dinner = _activity(id: 'a-dinner', endDate: _day20);
final _campaign = _activity(id: 'a-campaign', endDate: _day22);

PollResultEntry _entry(String memberId, String fullName, Map<DateTime, PollChoice> choices, {int guestCount = 0}) =>
    PollResultEntry(
      memberId: memberId,
      fullName: fullName,
      response: PollResponse(memberId: memberId, choices: choices, guestCount: guestCount),
    );

void main() {
  late FakePollResultRepository results;
  late GetPollResult useCase;

  setUp(() {
    results = FakePollResultRepository();
    useCase = GetPollResult(results);
  });

  PollResult value(Result<PollResult> result) => (result as Success<PollResult>).value;

  group('GetPollResult', () {
    // REQ-067: dinner on 12/20, João is going and takes 2: total people 3
    test('should return a total of 3 people for the dinner', () async {
      results.ofActivityResult = Result.success([
        _entry('joao', 'João Silva', {_day20: PollChoice.going}, guestCount: 2),
      ]);

      final result = value(await useCase(_dinner));

      expect(results.lookedUp, ['a-dinner']);
      expect(result.days, [_day20]);
      expect(result.totalPeople, 3);
      expect(result.goingOn(_day20).map((entry) => entry.fullName), ['João Silva']);
    });

    // REQ-067: campaign from 12/20 to 12/22, João takes 2 and marks "Vou" on the 21st and 22nd: total people 3;
    // days 21 and 22 "João Silva — vai", day 20 "João Silva — não vai"
    test('should return the 3 campaign days with João going on the 21st and 22nd', () async {
      results.ofActivityResult = Result.success([
        _entry('joao', 'João Silva', {
          _day20: PollChoice.notGoing,
          _day21: PollChoice.going,
          _day22: PollChoice.going,
        }, guestCount: 2),
      ]);

      final result = value(await useCase(_campaign));

      expect(results.lookedUp, ['a-campaign']);
      expect(result.days, [_day20, _day21, _day22]);
      expect(result.totalPeople, 3);
      expect(result.goingOn(_day21).map((entry) => entry.fullName), ['João Silva']);
      expect(result.goingOn(_day22).map((entry) => entry.fullName), ['João Silva']);
      expect(result.notGoingOn(_day20).map((entry) => entry.fullName), ['João Silva']);
    });

    // REQ-067: dinner on 12/20, João is going and takes 2, Maria is not going: total people 3
    test('should return a total of 3 people when Maria is not going', () async {
      results.ofActivityResult = Result.success([
        _entry('maria', 'Maria Souza', {_day20: PollChoice.notGoing}),
        _entry('joao', 'João Silva', {_day20: PollChoice.going}, guestCount: 2),
      ]);

      final result = value(await useCase(_dinner));

      expect(result.totalPeople, 3);
      expect(result.goingOn(_day20).map((entry) => entry.fullName), ['João Silva']);
      expect(result.notGoingOn(_day20).map((entry) => entry.fullName), ['Maria Souza']);
    });

    test('should pass on the failure of the repository', () async {
      results.ofActivityResult = const Result.failure(NetworkFailure());

      final result = await useCase(_dinner);

      expect(result, const Result<PollResult>.failure(NetworkFailure()));
    });
  });
}
