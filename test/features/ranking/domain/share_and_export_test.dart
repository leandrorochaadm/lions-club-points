import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_share_text.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_year_csv.dart';

const _year = LionsYear(2026);

Ranking _ranking(int count) => Ranking.from(
  year: _year,
  status: YearStatus.open(_year),
  scores: [
    for (var i = 0; i < count; i++)
      MemberScore(
        memberId: 'm$i',
        fullName: 'Associado $i',
        points: (count - i) * 10,
        participations: count - i,
      ),
  ],
);

void main() {
  group('mensagem para o grupo do WhatsApp', () {
    const build = BuildShareText();

    const link = 'https://lions-pontos.pages.dev/c/lions-ji-parana-7k2m';

    String textOf(int members) => build(
      ranking: _ranking(members),
      clubName: 'Lions Clube de Ji-Paraná',
      link: link,
      updatedAt: DateTime(2026, 7, 28),
    );

    test('traz o clube, o ano e a data de atualização', () {
      final text = textOf(3);
      expect(text, contains('2026-2027'));
      expect(text, contains('Lions Clube de Ji-Paraná'));
      expect(text, contains('28/07'));
    });

    test('com 50 associados, lista só os cinco primeiros lugares', () {
      final text = textOf(50);

      expect(text, contains('5º'));
      expect(text, isNot(contains('6º')));
      expect(text, contains('Aqui estão os 5 primeiros lugares.'));
      expect(text, contains('toque no endereço abaixo'));
    });

    test('empate na 5ª posição leva todos os empatados — o corte é por '
        'posição, não por quantidade de nomes', () {
      final text = build(
        ranking: Ranking.from(
          year: _year,
          status: YearStatus.open(_year),
          scores: const [
            MemberScore(
              memberId: 'm1',
              fullName: 'Ana Costa',
              points: 50,
              participations: 5,
            ),
            MemberScore(
              memberId: 'm2',
              fullName: 'Bruno Dias',
              points: 40,
              participations: 4,
            ),
            MemberScore(
              memberId: 'm3',
              fullName: 'Carlos Souza',
              points: 30,
              participations: 3,
            ),
            MemberScore(
              memberId: 'm4',
              fullName: 'Diana Alves',
              points: 20,
              participations: 2,
            ),
            // Três empatados na 5ª posição: os três entram.
            MemberScore(
              memberId: 'm5',
              fullName: 'Elena Rocha',
              points: 10,
              participations: 1,
            ),
            MemberScore(
              memberId: 'm6',
              fullName: 'Fábio Lima',
              points: 10,
              participations: 1,
            ),
            MemberScore(
              memberId: 'm7',
              fullName: 'Gustavo Melo',
              points: 10,
              participations: 1,
            ),
            // 8º — fora da mensagem.
            MemberScore(
              memberId: 'm8',
              fullName: 'Helena Braga',
              points: 5,
              participations: 1,
            ),
          ],
        ),
        clubName: 'Lions Clube de Ji-Paraná',
        link: link,
        updatedAt: DateTime(2026, 7, 28),
      );

      expect(text, contains('Elena Rocha'));
      expect(text, contains('Fábio Lima'));
      expect(text, contains('Gustavo Melo'));
      expect(text, isNot(contains('Helena Braga')));
      expect(text, isNot(contains('8º')));
    });

    test('quando todos cabem nos cinco lugares, a frase muda — dizer que '
        'falta lista mentiria', () {
      final text = textOf(4);

      expect(text, contains('4º'));
      expect(text, contains('Esta é a lista completa dos associados.'));
      expect(text, isNot(contains('Aqui estão os 5 primeiros lugares.')));
    });

    test('o rodapé traz o endereço e avisa que ele nunca muda', () {
      final text = textOf(10);
      expect(text, contains(link));
      expect(text, contains('Este endereço é sempre o mesmo.'));
    });

    test('o endereço vai com https e sozinho na linha, sem ponto final', () {
      final lines = textOf(10).split('\n');
      expect(lines, contains(link));
      expect(link, startsWith('https://'));
    });

    test('cada colocado é separado por uma linha em branco', () {
      final lines = textOf(10).split('\n');
      final first = lines.indexWhere((line) => line.startsWith('1º'));
      expect(lines[first + 1], isEmpty);
      expect(lines[first + 2], startsWith('2º'));
    });

    test('não usa jargão do sistema — quem lê é o associado no grupo', () {
      final text = textOf(50).toLowerCase();
      for (final word in const [
        'ranking',
        'link',
        'posição',
        'colocação',
        'leonístico',
        'pwa',
        'pontuação',
      ]) {
        expect(text, isNot(contains(word)), reason: 'não pode conter "$word"');
      }
    });

    test('cada linha traz posição, nome, pontos e participações', () {
      final text = textOf(1);
      expect(text, contains('1º  Associado 0 — 10 pontos (1 participação)'));
    });

    test('pluraliza participações', () {
      final text = textOf(2);
      expect(text, contains('(2 participações)'));
      expect(text, contains('(1 participação)'));
    });
  });

  group('planilha do ano', () {
    const build = BuildYearCsv();

    Activity activity({DateTime? canceledAt, String name = 'Reunião'}) =>
        Activity(
          id: 'a1',
          clubId: 'c1',
          activityTypeId: 't1',
          typeName: 'Reunião ordinária',
          name: name,
          date: DateTime(2026, 8, 5),
          points: 10,
          canceledAt: canceledAt,
        );

    test('traz o ranking e as atividades, com os mesmos números da tela', () {
      final csv = build(
        ranking: _ranking(2),
        activities: [activity()],
        attendeesByActivity: {
          'a1': ['Ana Costa', 'Carlos Souza'],
        },
      );

      expect(csv, contains('RANKING 2026-2027'));
      expect(csv, contains('ATIVIDADES 2026-2027'));
      expect(csv, contains('1;Associado 0;20;2'));
      expect(csv, contains('05/08/2026;Reunião;Reunião ordinária;10'));
      expect(csv, contains('Ana Costa, Carlos Souza'));
    });

    test('a atividade cancelada aparece em palavra, não em cor', () {
      final csv = build(
        ranking: _ranking(1),
        activities: [activity(canceledAt: DateTime(2026, 9))],
        attendeesByActivity: const {},
      );

      expect(csv, contains('CANCELADA'));
    });

    test('nome com ponto e vírgula não quebra a coluna', () {
      final csv = build(
        ranking: _ranking(1),
        activities: [activity(name: 'Campanha; do agasalho')],
        attendeesByActivity: const {},
      );

      expect(csv, contains('"Campanha; do agasalho"'));
    });

    test(
      'usa ponto e vírgula, que é o separador que o Excel em português lê',
      () {
        expect(BuildYearCsv.separator, ';');
      },
    );
  });

  group('tabela de pontos', () {
    test('ordena alfabeticamente dentro de cada grupo', () {
      final table = PointsTable.from(
        activityTypes: const [
          PointsTableRow(name: 'Reunião ordinária', points: 10),
          PointsTableRow(name: 'Campanha', points: 15),
          PointsTableRow(name: 'Evento', points: 20),
        ],
        bonusReasons: const [
          PointsTableRow(name: 'Trazer associado novo', points: 20),
          PointsTableRow(name: 'Doação', points: 10),
        ],
      );

      expect(table.activityTypes.map((row) => row.name), [
        'Campanha',
        'Evento',
        'Reunião ordinária',
      ]);
      expect(table.bonusReasons.map((row) => row.name), [
        'Doação',
        'Trazer associado novo',
      ]);
    });
  });

  group('extrato', () {
    Statement statement(List<StatementEntry> entries) => Statement(
      memberId: 'm1',
      memberName: 'Maria Silva',
      year: _year,
      entries: entries,
    );

    final attendance = StatementEntry(
      date: DateTime(2026, 8, 5),
      kind: ParticipationKind.attendance,
      label: 'Reunião ordinária',
      points: 10,
    );
    final bonus = StatementEntry(
      date: DateTime(2026, 9, 3),
      kind: ParticipationKind.bonus,
      label: 'Trazer associado novo',
      points: 20,
      note: 'trouxe o João Pereira',
    );

    test('o total soma presenças e lançamentos avulsos', () {
      expect(statement([attendance, bonus]).total, 30);
    });

    test('cada presença ou avulso conta uma participação', () {
      expect(statement([attendance, bonus]).participations, 2);
    });

    test('a lista sai por data, com os dois tipos juntos', () {
      final ordered = statement([bonus, attendance]).byDate;
      expect(ordered.first.label, 'Reunião ordinária');
      expect(ordered.last.label, 'Trazer associado novo');
    });

    test('a observação existe só no lançamento avulso', () {
      expect(attendance.note, isNull);
      expect(bonus.note, 'trouxe o João Pereira');
    });

    test('extrato sem nada lançado tem total zero', () {
      expect(statement([]).total, 0);
      expect(statement([]).isEmpty, isTrue);
    });
  });
}
