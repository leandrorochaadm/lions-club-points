import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/usecases/parse_member_list.dart';

void main() {
  group('nome e sobrenome', () {
    test('divide o nome completo', () {
      final parsed = Member.splitFullName('Maria Silva');
      expect(parsed?.firstName, 'Maria');
      expect(parsed?.lastName, 'Silva');
    });

    test('o sobrenome composto fica inteiro', () {
      final parsed = Member.splitFullName('Vera Lúcia do Prado');
      expect(parsed?.firstName, 'Vera');
      expect(parsed?.lastName, 'Lúcia do Prado');
    });

    test('recusa quem só tem um nome', () {
      // 'Nome e sobrenome obrigatórios' é exigência do clube.
      expect(Member.splitFullName('Maria'), isNull);
      expect(Member.splitFullName('  '), isNull);
    });
  });

  group('lista colada', () {
    const parse = ParseMemberList();

    test('reconhece um nome por linha', () {
      final result = parse('Ana Costa\nCarlos Souza\nJoão Pereira');

      expect(result.recognized, 3);
      expect(result.names.first.firstName, 'Ana');
      expect(result.rejected, isEmpty);
    });

    test('ignora linhas em branco e espaços sobrando', () {
      final result = parse('\n  Ana Costa  \n\n Carlos Souza \n');
      expect(result.recognized, 2);
    });

    test('aceita lista separada por vírgula, vinda de planilha', () {
      final result = parse('Ana Costa, Carlos Souza; João Pereira');
      expect(result.recognized, 3);
    });

    test('separa as linhas sem sobrenome, para o secretário corrigir', () {
      final result = parse('Ana Costa\nCarlos\nJoão Pereira');

      expect(result.recognized, 2);
      expect(result.rejected, ['Carlos']);
    });

    test('nome repetido na mesma colagem entra uma vez só', () {
      final result = parse('Ana Costa\nAna Costa\nana costa');
      expect(result.recognized, 1);
    });

    test('preserva a ordem em que os nomes foram colados', () {
      final result = parse('Zuleica Andrade\nAna Costa');
      expect(result.names.map((name) => name.firstName), ['Zuleica', 'Ana']);
    });

    test('uma lista de 50 nomes entra inteira', () {
      final raw = [
        for (var i = 0; i < 50; i++) 'Nome$i Sobrenome$i',
      ].join('\n');
      expect(parse(raw).recognized, 50);
    });

    test('texto vazio não reconhece nada', () {
      expect(parse('').isEmpty, isTrue);
    });
  });

  group('associado', () {
    const member = Member(
      id: 'm1',
      clubId: 'c1',
      firstName: 'Maria',
      lastName: 'Silva',
    );

    test('nome completo junta nome e sobrenome', () {
      expect(member.fullName, 'Maria Silva');
    });

    test('quem saiu do clube fica fora da disputa, sem ser excluído', () {
      final left = member.copyWith(active: false);
      expect(left.isOutOfDispute, isTrue);
      // O histórico continua: o associado ainda existe, com o mesmo id.
      expect(left.id, member.id);
    });
  });
}
