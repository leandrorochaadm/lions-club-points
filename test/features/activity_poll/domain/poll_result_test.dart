import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

PollResultEntry _entry(
  String memberId,
  String fullName,
  Map<DateTime, PollChoice>? choices, {
  int guestCount = 0,
  String? whatsApp,
}) => PollResultEntry(
  memberId: memberId,
  fullName: fullName,
  response: choices == null ? null : PollResponse(memberId: memberId, choices: choices, guestCount: guestCount),
  whatsApp: whatsApp,
);

List<String> _names(List<PollResultEntry> entries) => [for (final entry in entries) entry.fullName];

void main() {
  group('PollResult on a single-day dinner', () {
    // REQ-067: dinner on 12/20, João is going and takes 2: total people 3
    test('should total 3 people when João is going with 2 guests', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('joao', 'João Silva', {_day20: PollChoice.going}, guestCount: 2),
        ],
      );

      expect(result.totalPeople, 3);
      expect(_names(result.goingOn(_day20)), ['João Silva']);
      expect(result.notGoingOn(_day20), isEmpty);
    });

    // REQ-067: dinner on 12/20, João is going and takes 2, Maria is not going: total people 3
    test('should total 3 people when João goes with 2 guests and Maria is not going', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('joao', 'João Silva', {_day20: PollChoice.going}, guestCount: 2),
          _entry('maria', 'Maria Souza', {_day20: PollChoice.notGoing}),
        ],
      );

      expect(result.totalPeople, 3);
      expect(_names(result.goingOn(_day20)), ['João Silva']);
      expect(_names(result.notGoingOn(_day20)), ['Maria Souza']);
    });
  });

  group('PollResult on a campaign of many days', () {
    // REQ-067: campaign from 12/20 to 12/22, João takes 2 and marks "Vou" on the 21st and 22nd: total people 3;
    // days 21 and 22 "João Silva — vai", day 20 "João Silva — não vai"
    test('should total 3 people once for the whole event and list João per day', () {
      final result = PollResult(
        days: [_day20, _day21, _day22],
        entries: [
          _entry('joao', 'João Silva', {
            _day20: PollChoice.notGoing,
            _day21: PollChoice.going,
            _day22: PollChoice.going,
          }, guestCount: 2),
        ],
      );

      expect(result.totalPeople, 3);
      expect(_names(result.goingOn(_day21)), ['João Silva']);
      expect(_names(result.goingOn(_day22)), ['João Silva']);
      expect(result.notGoingOn(_day21), isEmpty);
      expect(result.notGoingOn(_day22), isEmpty);
      expect(result.goingOn(_day20), isEmpty);
      expect(_names(result.notGoingOn(_day20)), ['João Silva']);
    });
  });

  group('PollResult lists', () {
    // REQ-067: each day lists who is going and who is not going in alphabetical order
    test('should list names in alphabetical order, ignoring accents and case', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('maria', 'Maria Souza', {_day20: PollChoice.going}),
          _entry('ana', 'ana Costa', {_day20: PollChoice.notGoing}),
          _entry('alvaro', 'Álvaro Lima', {_day20: PollChoice.going}),
          _entry('beto', 'Beto Ramos', {_day20: PollChoice.notGoing}),
          _entry('joao', 'João Silva', {_day20: PollChoice.going}),
          _entry('abel', 'Abel Nunes', {_day20: PollChoice.notGoing}),
        ],
      );

      expect(_names(result.goingOn(_day20)), ['Álvaro Lima', 'João Silva', 'Maria Souza']);
      expect(_names(result.notGoingOn(_day20)), ['Abel Nunes', 'ana Costa', 'Beto Ramos']);
    });

    // REQ-067: a member without an answer is neither going nor not going, and adds nobody to the total
    test('should leave a member without an answer out of the lists and of the total', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('joao', 'João Silva', {_day20: PollChoice.going}, guestCount: 2),
          _entry('carlos', 'Carlos Pereira', null),
        ],
      );

      expect(result.totalPeople, 3);
      expect(_names(result.goingOn(_day20)), ['João Silva']);
      expect(result.notGoingOn(_day20), isEmpty);
    });

    // REQ-067: a member not going on any day takes nobody to the total, even with guests recorded
    test('should add 0 people for a member not going on any day', () {
      final result = PollResult(
        days: [_day20, _day21],
        entries: [
          _entry('maria', 'Maria Souza', {_day20: PollChoice.notGoing, _day21: PollChoice.notGoing}),
        ],
      );

      expect(result.totalPeople, 0);
    });

    // REQ-067: with no answer at all the total is 0 and every day is empty
    test('should total 0 people and list nobody when there are no entries', () {
      final result = PollResult(days: [_day20], entries: const []);

      expect(result.totalPeople, 0);
      expect(result.goingOn(_day20), isEmpty);
      expect(result.notGoingOn(_day20), isEmpty);
    });
  });

  group('PollResult.withoutResponse', () {
    // REQ-068: on 12/19, Carlos without an answer, with Access (69) 99999-0004: 1 name with the WhatsApp
    test('should list Carlos without an answer with the WhatsApp of his Access', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('joao', 'João Silva', {_day20: PollChoice.going}, whatsApp: '69999990001'),
          _entry('carlos', 'Carlos Menezes', null, whatsApp: '69999990004'),
        ],
      );

      expect(result.withoutResponse, [_entry('carlos', 'Carlos Menezes', null, whatsApp: '69999990004')]);
      expect(result.withoutResponse.single.whatsApp, '69999990004');
      expect(result.allResponded, isFalse);
    });

    // REQ-068: Antônio without a cell phone and without Access: 1 name without WhatsApp
    test('should list Antônio without an answer and without WhatsApp when he has no Access', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('maria', 'Maria Souza', {_day20: PollChoice.notGoing}, whatsApp: '69999990002'),
          _entry('antonio', 'Antônio Ribeiro', null),
        ],
      );

      expect(result.withoutResponse, [_entry('antonio', 'Antônio Ribeiro', null)]);
      expect(result.withoutResponse.single.whatsApp, isNull);
      expect(result.allResponded, isFalse);
    });

    // REQ-068: all 30 members answered: 0 names without an answer
    test('should list nobody when all 30 members answered', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          for (var i = 1; i <= 30; i++)
            _entry('m$i', 'Associado $i', {_day20: i.isEven ? PollChoice.going : PollChoice.notGoing}),
        ],
      );

      expect(result.withoutResponse, isEmpty);
      expect(result.allResponded, isTrue);
    });

    // REQ-068: the members without an answer come in alphabetical order, ignoring accents and case
    test('should list the members without an answer in alphabetical order', () {
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('carlos', 'Carlos Menezes', null, whatsApp: '69999990004'),
          _entry('joao', 'João Silva', {_day20: PollChoice.going}),
          _entry('beto', 'beto Ramos', null),
          _entry('antonio', 'Antônio Ribeiro', null),
          _entry('alvaro', 'Álvaro Lima', null),
        ],
      );

      expect(_names(result.withoutResponse), ['Álvaro Lima', 'Antônio Ribeiro', 'beto Ramos', 'Carlos Menezes']);
    });
  });

  group('PollResultEntry and PollResult equality', () {
    test('should be equal with the same fields and different when one field changes', () {
      final response = PollResponse(memberId: 'joao', choices: {_day20: PollChoice.going}, guestCount: 2);
      final entry = PollResultEntry(memberId: 'joao', fullName: 'João Silva', response: response);
      final same = PollResultEntry(memberId: 'joao', fullName: 'João Silva', response: response);

      expect(entry, same);
      expect(entry.hashCode, same.hashCode);
      expect(entry, isNot(PollResultEntry(memberId: 'maria', fullName: 'João Silva', response: response)));
      expect(entry, isNot(PollResultEntry(memberId: 'joao', fullName: 'Maria Souza', response: response)));
      expect(entry, isNot(const PollResultEntry(memberId: 'joao', fullName: 'João Silva', response: null)));
      expect(
        entry,
        isNot(PollResultEntry(memberId: 'joao', fullName: 'João Silva', response: response, whatsApp: '69999990001')),
      );

      final result = PollResult(days: [_day20], entries: [entry]);
      final sameResult = PollResult(days: [_day20], entries: [same]);

      expect(result, sameResult);
      expect(result.hashCode, sameResult.hashCode);
      expect(result, isNot(PollResult(days: [_day21], entries: [entry])));
      expect(result, isNot(PollResult(days: [_day20], entries: const [])));
    });
  });
}
