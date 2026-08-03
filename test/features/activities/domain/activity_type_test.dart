import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';

ActivityType _offered(String id) => ActivityType(id: id, clubId: 'c1', name: id, defaultPoints: 5);

ActivityType _archived(String id) => ActivityType(
  id: id,
  clubId: 'c1',
  name: id,
  defaultPoints: 5,
  archivedAt: DateTime(2026),
);

void main() {
  group('ActivityType', () {
    test('isOffered é falso só quando há data de arquivamento', () {
      expect(_offered('a').isOffered, isTrue);
      expect(_archived('a').isOffered, isFalse);
    });

    test('countOffered ignora os arquivados', () {
      final types = [_offered('a'), _offered('b'), _archived('c'), _archived('d')];

      expect(ActivityType.countOffered(types), 2);
    });

    test('countOffered de lista vazia é zero', () {
      expect(ActivityType.countOffered(const []), 0);
    });

    test('canOfferMore é verdadeiro em 19 e falso em 20', () {
      final dezenove = [for (var i = 0; i < 19; i++) _offered('t$i')];

      expect(ActivityType.canOfferMore(dezenove), isTrue);
      expect(ActivityType.canOfferMore([...dezenove, _offered('t19')]), isFalse);
    });

    test('canOfferMore é verdadeiro com 19 oferecidos e muitos arquivados', () {
      // O invariante inteiro: arquivado não ocupa vaga. Contar a lista toda
      // barraria um clube que ainda tem vaga.
      final types = [
        for (var i = 0; i < 19; i++) _offered('t$i'),
        for (var i = 0; i < 40; i++) _archived('a$i'),
      ];

      expect(ActivityType.canOfferMore(types), isTrue);
    });

    test('o teto é 20', () {
      // Fixado num teste porque o número aparece também na mensagem da tela: se
      // um mudar sem o outro, o aviso passa a mentir.
      expect(ActivityType.maxOfferedPerClub, 20);
    });

    test('pontuação válida começa em 1: zero e negativo não são pontuação', () {
      // Zero engordaria a contagem de participações sem somar nada, mudando o
      // desempate do ranking em favor de quem lançou mais nadas. Negativo seria
      // punição, e punir não está no regulamento do clube.
      expect(ActivityType.minPoints, 1);
      expect(ActivityType.isValidPoints(0), isFalse);
      expect(ActivityType.isValidPoints(-5), isFalse);
      expect(ActivityType.isValidPoints(1), isTrue);
      expect(ActivityType.isValidPoints(10), isTrue);
    });

    test('descrição é opcional', () {
      expect(_offered('a').description, isNull);
      expect(
        _offered('a').copyWith(description: 'Explica o tipo.').description,
        'Explica o tipo.',
      );
    });
  });

  group('GlobalCause', () {
    test('isOffered é falso só quando há data de arquivamento', () {
      const causa = GlobalCause(id: 'c', name: 'Fome');

      expect(causa.isOffered, isTrue);
      expect(causa.copyWith(archivedAt: DateTime(2026)).isOffered, isFalse);
    });

    test('duas causas com o mesmo id e nome são iguais', () {
      // Freezed dá igualdade por valor, e o dropdown do formulário depende dela
      // para reconhecer a opção escolhida.
      expect(
        const GlobalCause(id: 'c1', name: 'Visão'),
        const GlobalCause(id: 'c1', name: 'Visão'),
      );
    });

    test('a causa não tem clube: a lista é do Lions, não do clube', () {
      // Afirmado como teste porque é a única entidade assim, e acrescentar um
      // `clubId` aqui seria a forma natural — e errada — de "consertar" a
      // assimetria.
      const causa = GlobalCause(id: 'c1', name: 'Diabetes');

      expect(causa.toString(), isNot(contains('clubId')));
    });
  });
}
