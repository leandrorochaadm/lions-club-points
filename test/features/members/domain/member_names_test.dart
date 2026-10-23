import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/member_names.dart';

const _ana = Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa');
const _gone = Member(id: 'm2', clubId: 'c1', firstName: 'Pedro', lastName: 'Lima', active: false);

void main() {
  group('clean', () {
    test('trims both parts', () {
      expect(MemberNames.clean('  Ana ', ' Costa '), (firstName: 'Ana', lastName: 'Costa'));
    });

    test('empty part returns null', () {
      expect(MemberNames.clean('', 'Costa'), isNull);
      expect(MemberNames.clean('Ana', '   '), isNull);
    });
  });

  group('isTaken', () {
    test('exact match is taken, case matters', () {
      expect(MemberNames.isTaken([_ana], (firstName: 'Ana', lastName: 'Costa')), isTrue);
      expect(MemberNames.isTaken([_ana], (firstName: 'ana', lastName: 'Costa')), isFalse);
    });

    test('inactive member still counts', () {
      expect(MemberNames.isTaken([_gone], (firstName: 'Pedro', lastName: 'Lima')), isTrue);
    });

    test('exceptId skips the member itself', () {
      expect(MemberNames.isTaken([_ana], (firstName: 'Ana', lastName: 'Costa'), exceptId: 'm1'), isFalse);
    });
  });

  group('notTaken', () {
    test('drops existing, dedupes, trims and keeps order', () {
      final result = MemberNames.notTaken(
        [_ana],
        [
          (firstName: ' Ana', lastName: 'Costa '),
          (firstName: 'Carlos', lastName: 'Souza'),
          (firstName: 'Carlos ', lastName: 'Souza'),
          (firstName: 'João', lastName: 'Pereira'),
          (firstName: '', lastName: 'X'),
        ],
      );
      expect(result, [
        (firstName: 'Carlos', lastName: 'Souza'),
        (firstName: 'João', lastName: 'Pereira'),
      ]);
    });

    test('everything existing or empty list returns empty', () {
      expect(MemberNames.notTaken([_ana], [(firstName: 'Ana', lastName: 'Costa')]), isEmpty);
      expect(MemberNames.notTaken([_ana], const []), isEmpty);
    });
  });
}
