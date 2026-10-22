import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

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

class _Repository implements ClubRepository {
  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(YearStatus.open(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Publisher implements PublicSnapshotPublisher {
  final calls = <(String, LionsYear)>[];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year));
    return const Result.success(null);
  }
}

void main() {
  testWidgets('closing the year should publish the closed year with the screen club', (tester) async {
    final publisher = _Publisher();
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubRankingProvider('c1', _year).overrideWith(
          (ref) async => Ranking.from(
            year: _year,
            scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
            status: YearStatus.open(_year),
            hasActivity: true,
          ),
        ),
        closeYearProvider.overrideWith((ref) => CloseYear(_Repository(), publisher: publisher)),
      ],
    );
    addTearDown(container.dispose);

    await pumpAppWithRouter(tester, const CloseYearPage(), container: container);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byKey(CloseYearKeys.submitBar), matching: find.byType(ElevatedButton)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encerrar o ano').last);
    await tester.pumpAndSettle();

    expect(publisher.calls, [('c1', _year)]);
  });
}
