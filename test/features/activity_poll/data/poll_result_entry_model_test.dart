import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/data/models/poll_result_entry_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

PollResultEntryModel _model({
  String memberId = 'joao',
  String fullName = 'João Silva',
  int? guestCount = 2,
  Map<String, String>? choices = const {'2026-12-20': 'going'},
}) => PollResultEntryModel(memberId: memberId, fullName: fullName, guestCount: guestCount, choices: choices);

void main() {
  group('PollResultEntryModel', () {
    // REQ-067: dinner of 12/20, João is going and takes 2: his row has "going" and 2 guests
    test('should build the entry of a member who is going', () {
      final entry = PollResultEntryModel.fromJson(const {
        'member_id': 'joao',
        'full_name': 'João Silva',
        'guest_count': 2,
        'choices': {'2026-12-20': 'going'},
      }).toEntity();

      expect(
        entry,
        PollResultEntry(
          memberId: 'joao',
          fullName: 'João Silva',
          response: PollResponse(memberId: 'joao', choices: {DateTime(2026, 12, 20): PollChoice.going}, guestCount: 2),
        ),
      );
      expect(entry.response!.peopleCount, 3);
    });

    // REQ-067: dinner of 12/20, Maria is not going: her row has "not going" and nobody along
    test('should build the entry of a member who is not going', () {
      final entry = PollResultEntryModel.fromJson(const {
        'member_id': 'maria',
        'full_name': 'Maria Souza',
        'guest_count': 0,
        'choices': {'2026-12-20': 'not_going'},
      }).toEntity();

      expect(
        entry.response,
        PollResponse(memberId: 'maria', choices: {DateTime(2026, 12, 20): PollChoice.notGoing}, guestCount: 0),
      );
      expect(entry.response!.peopleCount, 0);
    });

    // REQ-067: campaign from 12/20 to 12/22, João takes 2 and is going on the 21st and 22nd: one choice per day
    test('should read one choice per day of a multi-day activity', () {
      final entry = PollResultEntryModel.fromJson(const {
        'member_id': 'joao',
        'full_name': 'João Silva',
        'guest_count': 2,
        'choices': {'2026-12-20': 'not_going', '2026-12-21': 'going', '2026-12-22': 'going'},
      }).toEntity();

      expect(entry.response!.choices, {
        DateTime(2026, 12, 20): PollChoice.notGoing,
        DateTime(2026, 12, 21): PollChoice.going,
        DateTime(2026, 12, 22): PollChoice.going,
      });
      expect(entry.response!.peopleCount, 3);
    });

    // REQ-067: an active member who has not answered comes with null choices and number
    test('should build an entry without response when the member has not answered', () {
      final entry = PollResultEntryModel.fromJson(const {
        'member_id': 'carlos',
        'full_name': 'Carlos Menezes',
        'guest_count': null,
        'choices': null,
      }).toEntity();

      expect(entry, const PollResultEntry(memberId: 'carlos', fullName: 'Carlos Menezes', response: null));
    });

    // REQ-067: the only answers are "going" and "not going"
    test('should throw on an unknown choice', () {
      expect(() => _model(choices: const {'2026-12-20': 'maybe'}).toEntity(), throwsFormatException);
    });

    // REQ-067: two rows with the same data are the same entry
    test('should compare by value', () {
      expect(_model(), _model());
      expect(_model().hashCode, _model().hashCode);
      expect(_model(memberId: 'maria'), isNot(_model()));
      expect(_model(fullName: 'João Souza'), isNot(_model()));
      expect(_model(guestCount: 3), isNot(_model()));
      expect(_model(choices: const {'2026-12-20': 'not_going'}), isNot(_model()));
      expect(_model(guestCount: null, choices: null), isNot(_model()));
    });
  });
}
