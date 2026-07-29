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

    String textOf(int members) => build(
      ranking: _ranking(members),
      clubName: 'Lions Clube de Ji-Paraná',
      link: 'lions-pontos.pages.dev/c/lions-ji-parana-7k2m',
      updatedAt: DateTime(2026, 7, 28),
    );

    test('traz o clube, o ano e a data de atualização', () {
      final text = textOf(3);
      expect(text, contains('2026-2027'));
      expect(text, contains('Lions Clube de Ji-Paraná'));
      expect(text, contains('28/07'));
    });

    test('com 50 associados, lista só os dez primeiros', () {
      final text = textOf(50);

      expect(text, contains('10º'));
      expect(text, isNot(contains('11º')));
      // E avisa que a lista completa está no link.
      expect(text, contains('Veja a lista completa'));
    });

    test('com dez ou menos, a mensagem já é a lista completa', () {
      final text = textOf(8);

      expect(text, contains('8º'));
      expect(text, isNot(contains('lista completa')));
      expect(text, contains('Veja o ranking atualizado quando quiser'));
    });

    test('o rodapé traz o link e avisa que ele nunca muda', () {
      final text = textOf(5);
      expect(text, contains('lions-pontos.pages.dev/c/lions-ji-parana-7k2m'));
      expect(text, contains('Este link é sempre o mesmo.'));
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
