import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);

PollResultEntry _entry(String memberId, String fullName, Map<DateTime, PollChoice>? choices) => PollResultEntry(
  memberId: memberId,
  fullName: fullName,
  response: choices == null ? null : PollResponse(memberId: memberId, choices: choices, guestCount: 0),
);

void main() {
  group('PollResult.choiceOf', () {
    final dinner = PollResult(
      days: [_day20],
      entries: [
        _entry('joao', 'João Silva', {_day20: PollChoice.going}),
        _entry('carlos', 'Carlos Pereira', {_day20: PollChoice.notGoing}),
        _entry('pedro', 'Pedro Lima', null),
      ],
    );

    // REQ-085: João answered "Vou" for 12/20 and marked attendance on 12/20: 1 "Disse que ia" hint
    test('should answer going for João on 12/20', () {
      expect(dinner.choiceOf(memberId: 'joao', day: _day20), PollChoice.going);
    });

    // REQ-085: Carlos answered "Não vou" for 12/20 and marked attendance on 12/20: 1 "Disse que não ia" hint
    test('should answer not going for Carlos on 12/20', () {
      expect(dinner.choiceOf(memberId: 'carlos', day: _day20), PollChoice.notGoing);
    });

    // REQ-085: Pedro did not answer and marked attendance on 12/20: 0 hints
    test('should answer null for Pedro, who did not answer', () {
      expect(dinner.choiceOf(memberId: 'pedro', day: _day20), isNull);
    });

    test('should answer null for a member out of the result', () {
      expect(dinner.choiceOf(memberId: 'maria', day: _day20), isNull);
    });

    test('should answer null for a day the member did not answer', () {
      expect(dinner.choiceOf(memberId: 'joao', day: _day21), isNull);
    });

    // REQ-085: João answered "Vou" for 12/20 and "Não vou" for 12/21, marked attendance on 12/21: 1 "Disse que não ia"
    test('should answer the choice of the day of the attendance on a two-day event', () {
      final campaign = PollResult(
        days: [_day20, _day21],
        entries: [
          _entry('joao', 'João Silva', {_day20: PollChoice.going, _day21: PollChoice.notGoing}),
        ],
      );

      expect(campaign.choiceOf(memberId: 'joao', day: _day21), PollChoice.notGoing);
      expect(campaign.choiceOf(memberId: 'joao', day: _day20), PollChoice.going);
    });

    // REQ-085: the board marked "Vou" for Antônio and he marked attendance: 1 "Disse que ia" hint
    test('should answer going for Antônio, whose answer the board marked', () {
      // REQ-069: the answer the board marks is stored as the member's own answer.
      final result = PollResult(
        days: [_day20],
        entries: [
          _entry('antonio', 'Antônio Souza', {_day20: PollChoice.going}),
        ],
      );

      expect(result.choiceOf(memberId: 'antonio', day: _day20), PollChoice.going);
    });
  });
}
