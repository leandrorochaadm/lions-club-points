import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/points_table_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'lions-ji-parana-7k2m';

void main() {
  group('extrato', () {
    Statement statement({int? position}) => Statement(
      memberId: 'm1',
      memberName: 'Maria Silva',
      year: _year,
      position: position,
      entries: [
        StatementEntry(
          date: DateTime(2026, 8, 5),
          kind: ParticipationKind.attendance,
          label: 'Reunião ordinária',
          points: 10,
        ),
        StatementEntry(
          date: DateTime(2026, 9, 3),
          kind: ParticipationKind.bonus,
          label: 'Trazer associado novo',
          points: 20,
          note: 'trouxe o João Pereira',
        ),
      ],
    );

    ProviderContainer container({int? position}) => ProviderContainer(
      overrides: [
        publicMemberStatementProvider(
          _slug,
          _year,
          'm1',
        ).overrideWith((ref) async => statement(position: position)),
      ],
    );

    testWidgets('presenças e avulsos aparecem na mesma lista', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: container(),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(RankingKeys.statementList), findsOneWidget);
      expect(find.text('Reunião ordinária'), findsOneWidget);
      expect(find.text('Trazer associado novo'), findsOneWidget);
    });

    testWidgets('a observação aparece nos avulsos', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: container(),
      );
      await tester.pumpAndSettle();

      expect(find.text('"trouxe o João Pereira"'), findsOneWidget);
    });

    testWidgets('o total soma os dois tipos de participação', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: container(),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(RankingKeys.statementTotal),
          matching: find.text('Total'),
        ),
        findsOneWidget,
      );
      expect(find.text('30 pontos · 2 participações'), findsOneWidget);
    });

    testWidgets('mostra a colocação quando o associado concorre', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: container(position: 1),
      );
      await tester.pumpAndSettle();

      expect(find.text('1º lugar em 2026-2027'), findsOneWidget);
    });

    testWidgets(
      'pela lista de associados, com login, alcança qualquer um — inclusive '
      'quem não concorre',
      (tester) async {
        // O extrato privado busca por `memberStatementProvider`, não pelo
        // público: é o caminho que alcança dirigentes e quem saiu do clube,
        // sem passar pelo slug.
        await pumpApp(
          tester,
          const StatementPage.private(memberId: 'm1', year: _year),
          container: ProviderContainer(
            overrides: [
              memberStatementProvider(
                'm1',
                _year,
              ).overrideWith((ref) async => statement()),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Reunião ordinária'), findsOneWidget);
        expect(find.text('Trazer associado novo'), findsOneWidget);
      },
    );

    testWidgets('falha ao carregar o extrato oferece tentar de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            publicMemberStatementProvider(
              _slug,
              _year,
              'm1',
            ).overrideWith((ref) async => throw const NetworkFailure()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('tabela de pontos', () {
    Finder rowTexts() => find.descendant(
      of: find.byKey(RankingKeys.pointsTableList),
      matching: find.byType(Text),
    );

    testWidgets('lista os dois grupos em ordem alfabética', (tester) async {
      await pumpApp(
        tester,
        const PointsTablePage(slug: _slug),
        container: ProviderContainer(
          overrides: [
            publicPointsTableProvider(_slug).overrideWith(
              (ref) async => PointsTable.from(
                activityTypes: const [
                  PointsTableRow(name: 'Reunião ordinária', points: 10),
                  PointsTableRow(name: 'Campanha', points: 15),
                  PointsTableRow(name: 'Evento', points: 20),
                ],
                bonusReasons: const [
                  PointsTableRow(name: 'Trazer associado novo', points: 20),
                  PointsTableRow(name: 'Doação', points: 10),
                ],
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final names = tester
          .widgetList<Text>(rowTexts())
          .map((text) => text.data)
          .whereType<String>()
          .where(
            (text) => const [
              'Campanha',
              'Evento',
              'Reunião ordinária',
              'Doação',
              'Trazer associado novo',
            ].contains(text),
          )
          .toList();

      expect(names, [
        'Campanha',
        'Evento',
        'Reunião ordinária',
        'Doação',
        'Trazer associado novo',
      ]);
    });

    testWidgets('traz a nota de rodapé sobre presença', (tester) async {
      await pumpApp(
        tester,
        const PointsTablePage(slug: _slug),
        container: ProviderContainer(
          overrides: [
            publicPointsTableProvider(_slug).overrideWith(
              (ref) async => PointsTable.from(
                activityTypes: const [
                  PointsTableRow(name: 'Campanha', points: 15),
                ],
                bonusReasons: const [],
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Presença conta cheia, mesmo chegando atrasado.'),
        findsOneWidget,
      );
      expect(find.text('OUTRAS CONTRIBUIÇÕES'), findsNothing);
    });

    testWidgets('falha ao carregar a tabela oferece tentar de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const PointsTablePage(slug: _slug),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            publicPointsTableProvider(
              _slug,
            ).overrideWith((ref) async => throw const NetworkFailure()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
