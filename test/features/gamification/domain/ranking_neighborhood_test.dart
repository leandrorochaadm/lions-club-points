import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/gamification/domain/entities/ranking_neighborhood.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

const _currentYear = LionsYear(2026);
const _lastYear = LionsYear(2025);

const _maria = 'maria';
const _joao = 'joao';
const _president = 'president';

/// João is 3rd: Maria 1st, Ana 2nd, João 3rd, Carlos 4th. The president of the
/// year does not compete, so he is not in the scores.
const _scores = [
  MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 120, participations: 12),
  MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 115, participations: 13),
  MemberScore(memberId: _joao, fullName: 'João Pereira', points: 90, participations: 9),
  MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 40, participations: 4),
];

Ranking _ranking({LionsYear year = _currentYear, bool hasActivity = true, List<MemberScore> scores = _scores}) =>
    Ranking.from(year: year, scores: scores, status: YearStatus.open(year), hasActivity: hasActivity);

void main() {
  group('RankingNeighborhood.of', () {
    // REQ-076: João signed in, 3rd in the current year's ranking: 1 You card with "3rd place"
    test('should give João his 3rd position in the current year', () {
      final neighborhood = RankingNeighborhood.of(ranking: _ranking(), memberId: _joao, currentYear: _currentYear);

      expect(neighborhood, isNotNull);
      expect(neighborhood!.position, 3);
    });

    // REQ-076: João signed in opens last year's ranking: 0 You cards
    test('should give nothing for last year', () {
      final neighborhood = RankingNeighborhood.of(
        ranking: _ranking(year: _lastYear),
        memberId: _joao,
        currentYear: _currentYear,
      );

      expect(neighborhood, isNull);
    });

    // REQ-076: the president of the year signed in opens the ranking: 0 You cards
    test('should give nothing to the president of the year, who does not compete', () {
      final neighborhood = RankingNeighborhood.of(ranking: _ranking(), memberId: _president, currentYear: _currentYear);

      expect(neighborhood, isNull);
    });

    // REQ-076: current year without any participation recorded: 0 You cards
    test('should give nothing when the current year has no participation', () {
      final neighborhood = RankingNeighborhood.of(
        ranking: _ranking(hasActivity: false),
        memberId: _joao,
        currentYear: _currentYear,
      );

      expect(neighborhood, isNull);
    });

    // REQ-076: nobody competes in the year (no positions to show): 0 You cards
    test('should give nothing when the ranking has no members', () {
      final neighborhood = RankingNeighborhood.of(
        ranking: _ranking(scores: const []),
        memberId: _joao,
        currentYear: _currentYear,
      );

      expect(neighborhood, isNull);
    });

    // REQ-076: Maria signed in opens the ranking, with João 3rd: 1 You card with Maria's position, 0 with João's
    test("should give Maria her own position, not João's", () {
      final neighborhood = RankingNeighborhood.of(ranking: _ranking(), memberId: _maria, currentYear: _currentYear);

      expect(neighborhood, isNotNull);
      expect(neighborhood!.position, 1);
      expect(neighborhood.position, isNot(3));
    });

    test('should give the shared position to a tied member', () {
      final neighborhood = RankingNeighborhood.of(
        ranking: _ranking(
          scores: const [
            MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 120, participations: 12),
            MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 90, participations: 9),
            MemberScore(memberId: _joao, fullName: 'João Pereira', points: 90, participations: 9),
          ],
        ),
        memberId: _joao,
        currentYear: _currentYear,
      );

      expect(neighborhood!.position, 2);
    });
  });

  group('RankingNeighborhood.pointsToClimb', () {
    RankingNeighborhood? joaoIn(List<MemberScore> scores) => RankingNeighborhood.of(
      ranking: _ranking(scores: scores),
      memberId: _joao,
      currentYear: _currentYear,
    );

    // REQ-077: above with 40 points, João with 32: "Faltam 9 pontos para você subir de posição"
    test('should give 9 when the member above has 40 points and João 32', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 10, participations: 1),
      ]);

      expect(neighborhood!.pointsToClimb, 9);
    });

    // REQ-077: above with 33 points, João with 32: "Faltam 2 pontos para você subir de posição"
    test('should give 2 when the member above has 33 points and João 32', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 33, participations: 3),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
      ]);

      expect(neighborhood!.pointsToClimb, 2);
    });

    // REQ-077: above with 32 points and more participations, João with 32 (different positions):
    // "Falta 1 ponto para você subir de posição"
    test('should give 1 when the member above has the same points and more participations', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 32, participations: 5),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
      ]);

      expect(neighborhood!.position, 2);
      expect(neighborhood.pointsToClimb, 1);
    });

    // REQ-077: João 1st alone: 0 phrases of climbing a position
    test('should give nothing when João is 1st alone', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 50, participations: 5),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.pointsToClimb, isNull);
    });

    // REQ-077: only while João is not tied: a tie shows the tie phrase instead (REQ-079)
    test('should give nothing when another member shares João\'s position', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 25, participations: 3),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 20, participations: 2),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 20, participations: 2),
      ]);

      expect(neighborhood!.position, 2);
      expect(neighborhood.pointsToClimb, isNull);
    });

    // REQ-077: "the member just above" is the closest better position, not the leader
    test('should count from the member just above, not from the 1st place', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 90, participations: 9),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
      ]);

      expect(neighborhood!.position, 3);
      expect(neighborhood.pointsToClimb, 9);
    });
  });

  group('RankingNeighborhood.pointsToBePassed', () {
    RankingNeighborhood? joaoIn(List<MemberScore> scores) => RankingNeighborhood.of(
      ranking: _ranking(scores: scores),
      memberId: _joao,
      currentYear: _currentYear,
    );

    // REQ-078: João with 32 points, below with 25: "Faltam 8 pontos para alguém te passar"
    test('should give 8 when João has 32 points and the member below 25', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 25, participations: 2),
      ]);

      expect(neighborhood!.pointsToBePassed, 8);
    });

    // REQ-078: João with 32 points, below with 31: "Faltam 2 pontos para alguém te passar"
    test('should give 2 when João has 32 points and the member below 31', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 31, participations: 3),
      ]);

      expect(neighborhood!.pointsToBePassed, 2);
    });

    // REQ-078: João with 32 points and more participations, below with 32 (different positions):
    // "Falta 1 ponto para alguém te passar"
    test('should give 1 when the member below has the same points and fewer participations', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 5),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 32, participations: 3),
      ]);

      expect(neighborhood!.position, 2);
      expect(neighborhood.pointsToBePassed, 1);
    });

    // REQ-078: João in the last position: 0 warnings
    test('should give nothing when João is in the last position', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 35, participations: 3),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
      ]);

      expect(neighborhood!.position, 3);
      expect(neighborhood.pointsToBePassed, isNull);
    });

    // REQ-078: only while João is not 1st alone (REQ-079): João 1st with 50, 2nd with 42: 0 warnings
    test('should give nothing when João is 1st alone', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 50, participations: 5),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.pointsToBePassed, isNull);
    });

    // REQ-078: João and Maria 1st with 42 points, 3rd with 30: "Faltam 13 pontos para alguém te passar"
    test('should give 13 when João shares the 1st place and the 3rd has 30', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 42, participations: 4),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 30, participations: 3),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.pointsToBePassed, 13);
    });

    // REQ-078: João and Maria 3rd with 20 points, 2nd with 25, nobody below: 0 warnings
    test('should give nothing when João shares the last position', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 30, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 25, participations: 3),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 20, participations: 2),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 20, participations: 2),
      ]);

      expect(neighborhood!.position, 3);
      expect(neighborhood.pointsToBePassed, isNull);
    });

    // REQ-078: every member with 0 points: 0 warnings
    test('should give nothing when every member has 0 points', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 0, participations: 0),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 0, participations: 0),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 0, participations: 0),
      ]);

      expect(neighborhood!.pointsToBePassed, isNull);
    });

    // REQ-078: "the member just below" is the closest worse position, not the last place
    test('should count from the member just below, not from the last place', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 25, participations: 2),
        MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 5, participations: 1),
      ]);

      expect(neighborhood!.position, 2);
      expect(neighborhood.pointsToBePassed, 8);
    });
  });

  group('RankingNeighborhood.standing', () {
    RankingNeighborhood? joaoIn(List<MemberScore> scores) => RankingNeighborhood.of(
      ranking: _ranking(scores: scores),
      memberId: _joao,
      currentYear: _currentYear,
    );

    // REQ-079: João 1st with 50 points, 2nd with 42: "Você tem 8 pontos de vantagem", 0 warnings about the one below
    test('should give a lead of 8 when João is 1st with 50 and the 2nd has 42', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 50, participations: 5),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 10, participations: 1),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.standing, RankingStanding.lead);
      expect(neighborhood.leadPoints, 8);
      expect(neighborhood.isTied, isFalse);
      expect(neighborhood.pointsToClimb, isNull);
      expect(neighborhood.pointsToBePassed, isNull);
    });

    // REQ-079: João 1st with 43 points, 2nd with 42: "Você tem 1 ponto de vantagem"
    test('should give a lead of 1 when João is 1st with 43 and the 2nd has 42', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 43, participations: 4),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
      ]);

      expect(neighborhood!.standing, RankingStanding.lead);
      expect(neighborhood.leadPoints, 1);
    });

    // REQ-079: João 1st with 42 points and more participations, 2nd with 42: 0 points of lead,
    // "Você está na frente pelo número de participações"
    test('should be ahead by participations with 0 points of lead when the 2nd has the same points', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 42, participations: 6),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.isTied, isFalse);
      expect(neighborhood.leadPoints, 0);
      expect(neighborhood.standing, RankingStanding.aheadByParticipations);
      expect(neighborhood.pointsToBePassed, isNull);
    });

    // REQ-079: João and Maria 1st with 42 points, 3rd with 30: "Você está empatado. 1 ponto e você passa." and
    // "Faltam 13 pontos para alguém te passar"
    test('should be tied and keep the warning of 13 when João shares the 1st place', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 42, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 42, participations: 4),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 30, participations: 3),
      ]);

      expect(neighborhood!.position, 1);
      expect(neighborhood.standing, RankingStanding.tied);
      expect(neighborhood.isTied, isTrue);
      expect(neighborhood.leadPoints, isNull);
      expect(neighborhood.pointsToClimb, isNull);
      expect(neighborhood.pointsToBePassed, 13);
    });

    // REQ-079: João and Maria 3rd with 20 points, 2nd with 25, nobody below: "Você está empatado. 1 ponto e você
    // passa.", 0 phrases of climbing a position, 0 warnings
    test('should be tied with no climb and no warning when João shares the last position', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: 'ana', fullName: 'Ana Costa', points: 30, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 25, participations: 3),
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 20, participations: 2),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 20, participations: 2),
      ]);

      expect(neighborhood!.position, 3);
      expect(neighborhood.standing, RankingStanding.tied);
      expect(neighborhood.isTied, isTrue);
      expect(neighborhood.pointsToClimb, isNull);
      expect(neighborhood.pointsToBePassed, isNull);
      expect(neighborhood.leadPoints, isNull);
    });

    // REQ-079: every member with 0 points: "Você está empatado. 1 ponto e você passa.", 0 warnings
    test('should be tied with no warning when every member has 0 points', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 0, participations: 0),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 0, participations: 0),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 0, participations: 0),
      ]);

      expect(neighborhood!.standing, RankingStanding.tied);
      expect(neighborhood.isTied, isTrue);
      expect(neighborhood.pointsToBePassed, isNull);
      expect(neighborhood.leadPoints, isNull);
    });

    // REQ-079: below the 1st place and not tied, the card keeps the climb phrase (REQ-077), with no lead
    test('should be climbing with no lead when João is below the 1st place and not tied', () {
      final neighborhood = joaoIn(const [
        MemberScore(memberId: _maria, fullName: 'Maria Silva', points: 40, participations: 4),
        MemberScore(memberId: _joao, fullName: 'João Pereira', points: 32, participations: 3),
        MemberScore(memberId: 'carlos', fullName: 'Carlos Souza', points: 25, participations: 2),
      ]);

      expect(neighborhood!.standing, RankingStanding.climb);
      expect(neighborhood.isTied, isFalse);
      expect(neighborhood.leadPoints, isNull);
      expect(neighborhood.pointsToClimb, 9);
    });
  });

  group('RankingNeighborhood equality', () {
    test('should be equal when every field is equal', () {
      const a = RankingNeighborhood(position: 3);
      const b = RankingNeighborhood(position: 3);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('should be equal when position and pointsToClimb are equal', () {
      const a = RankingNeighborhood(position: 3, pointsToClimb: 9);
      const b = RankingNeighborhood(position: 3, pointsToClimb: 9);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('should differ when the position differs', () {
      expect(const RankingNeighborhood(position: 3), isNot(const RankingNeighborhood(position: 2)));
    });

    test('should differ when pointsToClimb differs', () {
      expect(
        const RankingNeighborhood(position: 3, pointsToClimb: 9),
        isNot(const RankingNeighborhood(position: 3, pointsToClimb: 4)),
      );
      expect(const RankingNeighborhood(position: 3, pointsToClimb: 9), isNot(const RankingNeighborhood(position: 3)));
    });

    test('should be equal when position, pointsToClimb and pointsToBePassed are equal', () {
      const a = RankingNeighborhood(position: 3, pointsToClimb: 9, pointsToBePassed: 8);
      const b = RankingNeighborhood(position: 3, pointsToClimb: 9, pointsToBePassed: 8);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('should be equal when every field, standing and leadPoints included, is equal', () {
      const a = RankingNeighborhood(position: 1, pointsToBePassed: 9, standing: RankingStanding.lead, leadPoints: 8);
      const b = RankingNeighborhood(position: 1, pointsToBePassed: 9, standing: RankingStanding.lead, leadPoints: 8);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('should differ when the standing differs', () {
      expect(
        const RankingNeighborhood(position: 1, standing: RankingStanding.tied),
        isNot(const RankingNeighborhood(position: 1, standing: RankingStanding.lead)),
      );
    });

    test('should differ when leadPoints differs', () {
      expect(
        const RankingNeighborhood(position: 1, standing: RankingStanding.lead, leadPoints: 8),
        isNot(const RankingNeighborhood(position: 1, standing: RankingStanding.lead, leadPoints: 5)),
      );
    });

    test('should differ when pointsToBePassed differs', () {
      expect(
        const RankingNeighborhood(position: 3, pointsToBePassed: 8),
        isNot(const RankingNeighborhood(position: 3, pointsToBePassed: 3)),
      );
      expect(
        const RankingNeighborhood(position: 3, pointsToBePassed: 8),
        isNot(const RankingNeighborhood(position: 3)),
      );
    });
  });
}
