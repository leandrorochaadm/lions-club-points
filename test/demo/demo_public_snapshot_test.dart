import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';

void main() {
  late DemoStore store;
  late DemoRankingRepository repository;
  late LionsYear current;

  setUp(() {
    final now = DateTime.now();
    store = DemoStore.seed(now);
    repository = DemoRankingRepository(store);
    current = LionsYear.fromDate(now);
  });

  test('publicClub and publicYear answer for the demo slug', () async {
    final club = (await repository.publicClub(store.club.slug)).valueOrNull;
    final year = (await repository.publicYear(store.club.slug, current)).valueOrNull;

    expect(club!.clubId, store.club.id);
    expect(year!.scores, isNotEmpty);
    expect(year.statements.keys.toSet(), year.scores.map((s) => s.memberId).toSet());
  });

  test('another slug answers null, not an error', () async {
    final club = await repository.publicClub('outro');
    final year = await repository.publicYear('outro', current);

    expect(club.failureOrNull, isNull);
    expect(club.valueOrNull, isNull);
    expect(year.valueOrNull, isNull);
  });

  test('hasPublicYear is true and save is a no-op', () async {
    final club = (await repository.publicClub(store.club.slug)).valueOrNull!;
    final year = (await repository.publicYear(store.club.slug, current)).valueOrNull!;

    expect((await repository.hasPublicYear(store.club.id, current)).valueOrNull, isTrue);
    expect((await repository.savePublicSnapshot(club, year)).failureOrNull, isNull);
  });
}
