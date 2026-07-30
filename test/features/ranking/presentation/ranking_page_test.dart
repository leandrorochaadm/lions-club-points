import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'lions-ji-parana-7k2m';

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

/// Um clube realista: empate no topo, cauda longa e quem não pontuou.
///
/// Presidente e secretário do ano **não estão nesta lista** — o repositório já
/// os deixa de fora, porque a elegibilidade é decidida na consulta.
final _scores = [
  const MemberScore(
    memberId: 'm1',
    fullName: 'Maria Silva',
    points: 120,
    participations: 12,
  ),
  const MemberScore(
    memberId: 'm2',
    fullName: 'João Pereira',
    points: 115,
    participations: 13,
  ),
  const MemberScore(
    memberId: 'm3',
    fullName: 'Ana Costa',
    points: 115,
    participations: 13,
  ),
  const MemberScore(
    memberId: 'm4',
    fullName: 'Carlos Souza',
    points: 90,
    participations: 9,
  ),
  const MemberScore(
    memberId: 'm5',
    fullName: 'Zuleica Andrade',
    points: 0,
    participations: 0,
  ),
];

ProviderContainer _container({
  YearStatus? status,
  List<MemberScore>? scores,
  List<LionsYear> years = const [_year],
}) => ProviderContainer(
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => years),
    publicRankingProvider(_slug, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: scores ?? _scores,
        status: status ?? YearStatus.open(_year),
        // Espelha o que o provider real faz: o ano tem atividade se está na
        // lista de anos do clube. Assim o cenário do teste não pode ficar
        // incoerente com o que a tela veria em produção.
        hasActivity: years.contains(_year),
      ),
    ),
  ],
);

void main() {
  testWidgets('mostra o clube, o ano e todas as posições', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lions Clube de Ji-Paraná'), findsOneWidget);
    expect(find.text('Ranking 2026-2027'), findsOneWidget);
    expect(find.byType(RankingRow), findsNWidgets(5));
  });

  testWidgets('empatados dividem a posição, e a seguinte pula', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final positions = tester
        .widgetList<RankingRow>(find.byType(RankingRow))
        .map((row) => row.entry.position)
        .toList();

    expect(positions, [1, 2, 2, 4, 5]);
  });

  testWidgets('quem tem zero aparece, no fim', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zuleica Andrade'), findsOneWidget);
    expect(find.text('0 pontos · 0 participações'), findsOneWidget);
  });

  testWidgets('a ordem exibida é a do domínio', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final names = tester
        .widgetList<RankingRow>(find.byType(RankingRow))
        .map((row) => row.entry.fullName)
        .toList();

    expect(names, [
      'Maria Silva',
      // Empate em pontos e participações: alfabético entre eles.
      'Ana Costa',
      'João Pereira',
      'Carlos Souza',
      'Zuleica Andrade',
    ]);
  });

  testWidgets('o visitante não vê as ações de quem lança', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Copiar'), findsNothing);
    expect(find.text('Planilha'), findsNothing);
    expect(find.text('+ Nova reunião'), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
    // A tabela de pontos, essa sim, é pública.
    expect(find.text('Tabela de pontos'), findsOneWidget);
  });

  testWidgets('o ano encerrado exibe a faixa de resultado oficial', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Resultado oficial'), findsOneWidget);
    expect(find.textContaining('30/06/2027'), findsOneWidget);
  });

  testWidgets('o ano reaberto troca a faixa, sem esconder a informação', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(
        status: YearStatus(
          year: _year,
          closedAt: DateTime(2027, 6, 30),
          reopenedAt: DateTime(2027, 7, 15),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Reaberto em 15/07/2027'), findsOneWidget);
  });

  testWidgets('com um ano só, o seletor não aparece', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-2027'), findsNothing);
  });

  testWidgets('com mais de um ano, o seletor oferece os anos com atividade', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const [_year, LionsYear(2025)]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('2026-2027'));
    await tester.pumpAndSettle();

    expect(find.text('2025-2026'), findsOneWidget);
  });

  testWidgets('clube sem ninguém concorrendo mostra o estado vazio, e o '
      'título fala de associado — não de atividade', (tester) async {
    // O ranking traz todos os elegíveis, inclusive quem tem zero. Logo, lista
    // vazia nunca significa "sem atividade": significa que não há quem
    // concorra. Anunciar atividade aqui era falso no único caso em que este
    // estado aparece.
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(scores: const []),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nenhum associado concorrendo'), findsOneWidget);
    expect(find.textContaining('Nenhuma atividade'), findsNothing);
    expect(find.byType(RankingRow), findsNothing);
  });

  testWidgets('no acesso público, o vazio não manda cadastrar nada — quem '
      'olha não pode', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(scores: const []),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Cadastre'), findsNothing);
    expect(
      find.textContaining('Assim que o clube cadastrar os associados'),
      findsOneWidget,
    );
  });

  testWidgets('ano sem atividade avisa e oferece os anos que existem, em vez '
      'de listar todo mundo com zero', (tester) async {
    // A condição vizinha do estado vazio: há associados de sobra, e mesmo
    // assim não há ranking a mostrar. Antes, a tela devolvia a lista inteira
    // zerada — que se lê como apuração errada, não como ano sem movimento.
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const [LionsYear(2025)]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não há atividades no ano 2026-2027.'), findsOneWidget);
    expect(find.text('Anos com atividade lançada:'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '2025-2026'), findsOneWidget);
    expect(find.byType(RankingRow), findsNothing);
  });

  testWidgets('clube que nunca lançou nada não oferece ano nenhum', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const []),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não há atividades no ano 2026-2027.'), findsOneWidget);
    expect(
      find.text('Este clube ainda não lançou nenhuma atividade.'),
      findsOneWidget,
    );
    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets('ano com atividade e associados continua listando normalmente', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RankingRow), findsNWidgets(5));
    expect(find.textContaining('Não há atividades'), findsNothing);
    expect(find.text('Nenhum associado concorrendo'), findsNothing);
  });

  testWidgets('só o primeiro lugar recebe o amarelo', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final positionTexts = tester
        .widgetList<Text>(find.byType(Text))
        .where((text) => text.data == '1º' || text.data == '2º')
        .toList();

    final first = positionTexts.firstWhere((text) => text.data == '1º');
    final second = positionTexts.firstWhere((text) => text.data == '2º');

    expect(first.style?.color, AppTheme.lionsYellow);
    expect(second.style?.color, isNot(AppTheme.lionsYellow));
  });

  testWidgets('a tela cabe em 320 px', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
