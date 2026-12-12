import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';
import 'package:tekton_core/tekton_core.dart' show HeroScope;

const _year = LionsYear(2026);

final _ranking = Ranking.from(
  year: _year,
  status: YearStatus.open(_year),
  hasActivity: true,
  scores: const [
    MemberScore(
      memberId: 'm1',
      fullName: 'Maria Silva',
      points: 120,
      participations: 12,
    ),
    MemberScore(
      memberId: 'm2',
      fullName: 'João Pereira',
      points: 90,
      participations: 9,
    ),
  ],
);

void main() {
  testWidgets('com cabeçalho, o primeiro item é ele — e as linhas seguintes '
      'continuam a partir da primeira posição', (tester) async {
    // Cobre o desvio de índice: com cabeçalho, a posição 0 é o cabeçalho e as
    // linhas do ranking começam a partir do índice 1, sem perder nem
    // duplicar ninguém.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RankingList(
            ranking: _ranking,
            header: const Text('cabeçalho do teste'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('cabeçalho do teste'), findsOneWidget);
    expect(find.byType(RankingRow), findsNWidgets(2));
    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('João Pereira'), findsOneWidget);
  });

  testWidgets('cabeçalho e rodapé juntos não atropelam as linhas do meio', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RankingList(
            ranking: _ranking,
            header: const Text('cabeçalho do teste'),
            footer: const Text('rodapé do teste'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('cabeçalho do teste'), findsOneWidget);
    expect(find.text('rodapé do teste'), findsOneWidget);
    expect(find.byType(RankingRow), findsNWidgets(2));
  });

  testWidgets('o nome da linha leva a tag do extrato', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RankingList(ranking: _ranking)),
      ),
    );
    await tester.pumpAndSettle();

    final hero = find.byWidgetPredicate((widget) => widget is Hero && widget.tag == HeroScope.list.tagFor('m1'));
    expect(hero, findsOneWidget);
    expect(find.descendant(of: hero, matching: find.text('Maria Silva')), findsOneWidget);
  });
}
