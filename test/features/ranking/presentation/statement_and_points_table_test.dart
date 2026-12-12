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
import 'package:tekton_core/tekton_core.dart' show HeroScope;

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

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
          label: 'Reunião ordinária',
          points: 10,
        ),
        StatementEntry(
          date: DateTime(2026, 9, 3),
          label: 'Trazer associado novo',
          points: 20,
          note: 'trouxe o João Pereira',
        ),
        // Linha com causa global: o extrato precisa mostrá-la, e ela não existia
        // antes desta refatoração.
        StatementEntry(
          date: DateTime(2026, 7, 29),
          label: 'Campanha do agasalho',
          points: 15,
          cause: 'Socorro em Catástrofes',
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

    testWidgets('o nome do cabeçalho leva a tag da linha do ranking', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: container(),
      );
      await tester.pumpAndSettle();

      final hero = find.byWidgetPredicate((widget) => widget is Hero && widget.tag == HeroScope.list.tagFor('m1'));
      expect(hero, findsOneWidget);
      expect(find.descendant(of: hero, matching: find.text('Maria Silva')), findsOneWidget);
    });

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

    testWidgets('o total soma todas as linhas, de uma origem só', (tester) async {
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
      expect(find.text('45 pontos · 3 eventos'), findsOneWidget);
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

    testWidgets('lista tudo numa ordem alfabética só, sem cabeçalho de grupo', (tester) async {
      await pumpApp(
        tester,
        const PointsTablePage.public(slug: _slug),
        container: ProviderContainer(
          overrides: [
            publicPointsTableProvider(_slug).overrideWith(
              (ref) async => PointsTable.from(const [
                PointsTableRow(name: 'Reunião ordinária', points: 10),
                PointsTableRow(name: 'Campanha', points: 15),
                PointsTableRow(name: 'Evento', points: 20),
                PointsTableRow(name: 'Trazer associado novo', points: 20),
                PointsTableRow(name: 'Doação', points: 10),
              ]),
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

      // Antes: 'Campanha, Evento, Reunião ordinária' e depois 'Doação, Trazer
      // associado novo' — a ordem valia dentro de cada grupo. Agora é uma ordem
      // só, e nenhum item precisa dizer de qual catálogo veio.
      expect(names, [
        'Campanha',
        'Doação',
        'Evento',
        'Reunião ordinária',
        'Trazer associado novo',
      ]);
    });

    testWidgets('mostra a descrição abaixo do nome, quando há', (tester) async {
      await pumpApp(
        tester,
        const PointsTablePage.public(slug: _slug),
        container: ProviderContainer(
          overrides: [
            publicPointsTableProvider(_slug).overrideWith(
              (ref) async => PointsTable.from(const [
                PointsTableRow(
                  name: 'Campanha',
                  description: 'Ação em prol da comunidade.',
                  points: 15,
                ),
                PointsTableRow(name: 'Evento', points: 20),
              ]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // A descrição ocupou o lugar do cabeçalho de grupo: explica o item em vez
      // de dizer de qual catálogo ele vinha.
      expect(find.text('Ação em prol da comunidade.'), findsOneWidget);
      // E o item sem descrição não ganha linha vazia.
      expect(find.text('Evento'), findsOneWidget);
    });

    testWidgets('traz a nota de rodapé sobre presença', (tester) async {
      await pumpApp(
        tester,
        const PointsTablePage.public(slug: _slug),
        container: ProviderContainer(
          overrides: [
            publicPointsTableProvider(_slug).overrideWith(
              (ref) async => PointsTable.from(const [
                PointsTableRow(name: 'Campanha', points: 15),
              ]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Presença conta cheia, mesmo chegando atrasado.'),
        findsOneWidget,
      );
      // Os cabeçalhos de grupo saíram com o catálogo único. Afirmado aqui porque
      // reintroduzi-los seria a forma natural de "organizar" a lista de novo.
      expect(find.text('OUTRAS CONTRIBUIÇÕES'), findsNothing);
      expect(find.text('ATIVIDADES'), findsNothing);
    });

    testWidgets('falha ao carregar a tabela oferece tentar de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const PointsTablePage.public(slug: _slug),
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
