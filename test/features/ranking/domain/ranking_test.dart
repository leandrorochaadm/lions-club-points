import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

const _year = LionsYear(2026);

MemberScore _score(
  String name, {
  required int points,
  required int participations,
}) => MemberScore(
  memberId: name.toLowerCase().replaceAll(' ', '-'),
  fullName: name,
  points: points,
  participations: participations,
);

Ranking _rank(List<MemberScore> scores, {bool hasActivity = true}) => Ranking.from(
  year: _year,
  scores: scores,
  status: YearStatus.open(_year),
  hasActivity: hasActivity,
);

void main() {
  group('ordem do ranking', () {
    test('ordena por pontos, do maior para o menor', () {
      final ranking = _rank([
        _score('Ana Costa', points: 90, participations: 9),
        _score('Maria Silva', points: 120, participations: 12),
        _score('João Pereira', points: 115, participations: 13),
      ]);

      expect(ranking.entries.map((entry) => entry.fullName), [
        'Maria Silva',
        'João Pereira',
        'Ana Costa',
      ]);
    });

    test('empate em pontos desempata por mais participações', () {
      final ranking = _rank([
        _score('Ana Costa', points: 115, participations: 11),
        _score('João Pereira', points: 115, participations: 13),
      ]);

      expect(ranking.entries.first.fullName, 'João Pereira');
      expect(ranking.entries.first.position, 1);
      expect(ranking.entries.last.position, 2);
    });

    test('empate em pontos e participações ordena por nome', () {
      // O critério alfabético não é estético: é o que torna a listagem
      // idêntica entre carregamentos.
      final ranking = _rank([
        _score('João Pereira', points: 115, participations: 13),
        _score('Ana Costa', points: 115, participations: 13),
      ]);

      expect(ranking.entries.map((entry) => entry.fullName), [
        'Ana Costa',
        'João Pereira',
      ]);
    });

    test('a ordem é a mesma em todo carregamento', () {
      final scores = [
        _score('Ana Costa', points: 115, participations: 13),
        _score('João Pereira', points: 115, participations: 13),
        _score('Zuleica Andrade', points: 0, participations: 0),
      ];

      final first = _rank(scores).entries.map((entry) => entry.fullName);
      final second = _rank(
        scores.reversed.toList(),
      ).entries.map((entry) => entry.fullName);

      expect(second, first);
    });
  });

  group('posições compartilhadas', () {
    test(
      'dois na primeira colocação aparecem como 1º, e o seguinte como 3º',
      () {
        final ranking = _rank([
          _score('Ana Costa', points: 120, participations: 12),
          _score('Maria Silva', points: 120, participations: 12),
          _score('João Pereira', points: 90, participations: 9),
        ]);

        expect(ranking.entries.map((entry) => entry.position), [1, 1, 3]);
      },
    );

    test('empate no meio da tabela também compartilha e pula a seguinte', () {
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
        _score('Ana Costa', points: 115, participations: 13),
        _score('João Pereira', points: 115, participations: 13),
        _score('Carlos Souza', points: 90, participations: 9),
      ]);

      expect(ranking.entries.map((entry) => entry.position), [1, 2, 2, 4]);
    });

    test('mesmo total de pontos com participações diferentes não é empate', () {
      final ranking = _rank([
        _score('Ana Costa', points: 115, participations: 13),
        _score('João Pereira', points: 115, participations: 11),
      ]);

      expect(ranking.entries.map((entry) => entry.position), [1, 2]);
    });
  });

  group('quem aparece', () {
    test('quem tem zero aparece, no fim da lista', () {
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
        _score('Zuleica Andrade', points: 0, participations: 0),
      ]);

      expect(ranking.entries.last.fullName, 'Zuleica Andrade');
      expect(ranking.entries.last.points, 0);
      expect(ranking.entries.length, 2);
    });

    test('não há corte de quantidade: todos entram', () {
      final scores = [
        for (var i = 0; i < 48; i++) _score('Associado $i', points: 48 - i, participations: 1),
      ];

      expect(_rank(scores).entries.length, 48);
      expect(_rank(scores).entries.last.position, 48);
    });
  });

  group('por que não há lista', () {
    final scores = [
      _score('Maria Silva', points: 120, participations: 12),
      _score('Zuleica Andrade', points: 0, participations: 0),
    ];

    test('com associados e atividade, há lista', () {
      expect(_rank(scores).blank, RankingBlank.none);
    });

    test('ano sem atividade não é ranking, é aviso — mesmo com o clube '
        'inteiro cadastrado', () {
      // O caso dos requisitos: abrir o endereço de um ano vazio. A lista
      // existe, cheia de zeros, e ainda assim não é ranking nenhum. Antes,
      // `isEmpty` era falso aqui e a tela devolvia os zeros sem avisar nada.
      final ranking = _rank(scores, hasActivity: false);

      expect(ranking.isEmpty, isFalse);
      expect(ranking.entries.length, 2);
      expect(ranking.blank, RankingBlank.yearWithoutActivity);
    });

    test('sem associado concorrendo, o motivo é a falta de gente', () {
      expect(_rank(const []).blank, RankingBlank.noMembers);
    });

    test('clube recém-cadastrado ouve falar de associado, não de ano', () {
      // As duas condições valem juntas. Mandar essa pessoa procurar um ano com
      // atividade seria mandá-la a lugar nenhum: o que falta é cadastrar
      // associado.
      expect(_rank(const [], hasActivity: false).blank, RankingBlank.noMembers);
    });
  });

  group('destaque do pódio', () {
    test('só o primeiro colocado é primeiro lugar', () {
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
        _score('Ana Costa', points: 90, participations: 9),
      ]);

      expect(ranking.entries.first.isFirstPlace, isTrue);
      expect(ranking.entries.last.isFirstPlace, isFalse);
    });

    test('as três primeiras posições são pódio', () {
      final ranking = _rank([
        for (var i = 0; i < 4; i++) _score('Associado $i', points: 100 - i, participations: 1),
      ]);

      expect(ranking.entries.map((entry) => entry.isPodium), [
        true,
        true,
        true,
        false,
      ]);
    });
  });

  group('associado mais atuante', () {
    test('é quem termina sozinho na frente', () {
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
        _score('Ana Costa', points: 90, participations: 9),
      ]);

      expect(ranking.topMember?.fullName, 'Maria Silva');
    });

    test('não existe quando há empate na liderança', () {
      // A tela mostra os dois; escolher um seria decidir a premiação.
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
        _score('Ana Costa', points: 120, participations: 12),
      ]);

      expect(ranking.topMember, isNull);
      expect(ranking.leaders.length, 2);
    });

    test('não existe quando ninguém pontuou', () {
      final ranking = _rank([
        _score('Maria Silva', points: 0, participations: 0),
      ]);

      expect(ranking.topMember, isNull);
    });
  });

  group('extrato público', () {
    test('reconhece quem está no ranking', () {
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
      ]);

      expect(ranking.includes('maria-silva'), isTrue);
      expect(ranking.includes('carlos-souza'), isFalse);
    });

    test('excludes é a mesma pergunta pelo avesso', () {
      // A faixa do ranking pergunta por aqui, em vez de negar `includes` na
      // tela: quem está logado é dirigente, e a ausência dele é a regra do ano
      // do mandato — não um dado faltando.
      final ranking = _rank([
        _score('Maria Silva', points: 120, participations: 12),
      ]);

      expect(ranking.excludes('carlos-souza'), isTrue);
      expect(ranking.excludes('maria-silva'), isFalse);
    });
  });

  group('mensagem compartilhada', () {
    test('traz só as cinco primeiras posições', () {
      final ranking = _rank([
        for (var i = 0; i < 50; i++) _score('Associado $i', points: 50 - i, participations: 1),
      ]);

      expect(ranking.topPositions(5).length, 5);
      expect(ranking.entries.length, 50);
    });

    test('o corte é por posição: empatados na última entram todos', () {
      final ranking = _rank([
        _score('Ana Costa', points: 50, participations: 5),
        _score('Bruno Dias', points: 40, participations: 4),
        _score('Carlos Souza', points: 30, participations: 3),
        _score('Diana Alves', points: 20, participations: 2),
        _score('Elena Rocha', points: 10, participations: 1),
        _score('Fábio Lima', points: 10, participations: 1),
        _score('Gustavo Melo', points: 10, participations: 1),
        _score('Helena Braga', points: 5, participations: 1),
      ]);

      final shown = ranking.topPositions(5);
      // Cinco posições, sete nomes — os três empatados em 5º.
      expect(shown.length, 7);
      expect(shown.last.position, 5);
      expect(
        shown.map((entry) => entry.fullName),
        isNot(contains('Helena Braga')),
      );
    });
  });
}
