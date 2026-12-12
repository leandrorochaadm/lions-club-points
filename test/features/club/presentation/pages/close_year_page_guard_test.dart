import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/screen_guard.dart';

const _year = LionsYear(2026);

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
  slug: 'modelo-7k2m',
);

const _scores = [
  MemberScore(memberId: 'm1', fullName: 'Maria Silva de Albuquerque', points: 120, participations: 12),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
      currentClubProvider.overrideWith((ref) async => _club),
      clubRankingProvider('c1', _year).overrideWith(
        (ref) async => Ranking.from(year: _year, scores: _scores, status: YearStatus.open(_year), hasActivity: true),
      ),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(clubRankingProvider('c1', _year), (_, _) {});
  return container;
}

void main() {
  testWidgets('close year screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const CloseYearPage(), container: _container);
  });
}
