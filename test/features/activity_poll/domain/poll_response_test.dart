import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';

import '../../../helpers/poll_response_fakes.dart';

PollResponse _response({String memberId = 'joao', PollChoice choice = PollChoice.going, int guestCount = 2}) =>
    PollResponse(memberId: memberId, choices: {dinnerDay: choice}, guestCount: guestCount);

void main() {
  group('PollResponse.peopleCount', () {
    // REQ-062: João answers "Vou" and takes 2: 3 people in the sum
    test('should count 3 people when going with 2 guests', () {
      final response = _response();

      expect(response.isGoing, isTrue);
      expect(response.peopleCount, 3);
    });

    // REQ-062: João answers "Vou" and takes 0: 1 person in the sum
    test('should count 1 person when going with 0 guests', () {
      expect(_response(guestCount: 0).peopleCount, 1);
    });

    // REQ-062: João answers "Vou" and takes 1: 2 people in the sum
    test('should count 2 people when going with 1 guest', () {
      expect(_response(guestCount: 1).peopleCount, 2);
    });

    // REQ-062: João answers "Vou" and takes 40: 41 people in the sum
    test('should count 41 people when going with 40 guests', () {
      expect(_response(guestCount: 40).peopleCount, 41);
    });

    // REQ-062: João answers "Não vou": 0 people in the sum
    test('should count 0 people when not going', () {
      final response = _response(choice: PollChoice.notGoing, guestCount: 0);

      expect(response.isGoing, isFalse);
      expect(response.peopleCount, 0);
    });

    // REQ-062: João answers "Não vou" with a number stored: still 0 people in the sum
    test('should count 0 people when not going even with a guest count', () {
      expect(_response(choice: PollChoice.notGoing, guestCount: 3).peopleCount, 0);
    });

    // REQ-062: one "Vou" among the days makes the member and the guests count once
    test('should count the member and the guests once when going on some day', () {
      final response = PollResponse(
        memberId: 'joao',
        choices: {
          DateTime(2026, 12, 20): PollChoice.notGoing,
          DateTime(2026, 12, 21): PollChoice.going,
          DateTime(2026, 12, 22): PollChoice.going,
        },
        guestCount: 2,
      );

      expect(response.isGoing, isTrue);
      expect(response.peopleCount, 3);
    });

    // REQ-062: without any choice nobody goes: 0 people in the sum
    test('should count 0 people when there is no choice', () {
      const response = PollResponse(memberId: 'joao', choices: {}, guestCount: 2);

      expect(response.isGoing, isFalse);
      expect(response.peopleCount, 0);
    });
  });

  group('PollResponse equality', () {
    // REQ-062: two answers with the same fields are equal
    test('should be equal by value', () {
      final first = _response();
      final second = _response();

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    // REQ-062: another member makes a different answer
    test('should differ when memberId changes', () {
      expect(_response(memberId: 'maria'), isNot(_response()));
    });

    // REQ-062: another choice on a day makes a different answer
    test('should differ when a day of choices changes', () {
      expect(_response(choice: PollChoice.notGoing), isNot(_response()));
      expect(
        PollResponse(memberId: 'joao', choices: {DateTime(2026, 12, 21): PollChoice.going}, guestCount: 2),
        isNot(_response()),
      );
    });

    // REQ-062: another number of guests makes a different answer
    test('should differ when guestCount changes', () {
      expect(_response(guestCount: 1), isNot(_response()));
    });
  });
}
