import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

void main() {
  group('Member.comparableName', () {
    // REQ-011: "João Silva" in the Club, someone asks for "joao  silva": both have the same comparable name
    test('should ignore case, accents and extra spaces', () {
      for (final name in ['João Silva', 'joao  silva', ' JOÃO SILVA ']) {
        expect(Member.comparableNameOf(name), 'joao silva', reason: name);
      }
    });

    // REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza Lima": different names
    test('should differ when a word is added', () {
      expect(Member.comparableNameOf('Maria Souza Lima'), isNot(Member.comparableNameOf('Maria Souza')));
    });

    // REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza": same comparable name
    test('should compare the full name of the member', () {
      const member = Member(id: 'member-1', clubId: 'club-de', firstName: 'Maria', lastName: 'Souza');

      expect(member.comparableName, 'maria souza');
      expect(member.comparableName, Member.comparableNameOf('Maria Souza'));
    });

    // REQ-011: names are compared without accents, in every accented letter of Portuguese
    test('should replace each accented letter by its plain one', () {
      expect(Member.accentedLetters.length, Member.plainLetters.length);
      expect(Member.comparableNameOf(Member.accentedLetters), Member.plainLetters.toLowerCase());
    });

    // REQ-011: an empty name or only spaces has an empty comparable name
    test('should return an empty text for a blank name', () {
      expect(Member.comparableNameOf(''), '');
      expect(Member.comparableNameOf('   '), '');
    });
  });
}
