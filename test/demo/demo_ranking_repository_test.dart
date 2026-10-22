import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';

void main() {
  late DemoStore store;
  late DemoRankingRepository ranking;
  late ComputeScores compute;
  late LionsYear current;

  setUp(() {
    final now = DateTime.now();
    store = DemoStore.seed(now);
    ranking = DemoRankingRepository(store);
    current = LionsYear.fromDate(now);
    compute = ComputeScores(
      sources: ranking,
      activities: DemoActivityRepository(store),
      attendances: DemoAttendanceRepository(store),
      now: () => now,
    );
  });

  Future<Set<String>> ids(LionsYear year) async =>
      (await compute.scores(store.club.id, year)).valueOrNull!.map((s) => s.memberId).toSet();

  test('ComputeScores matches DemoRankingRepository.scores in both years', () async {
    for (final year in [current, current.previous]) {
      final computed = (await compute.scores(store.club.id, year)).valueOrNull;
      final demo = (await ranking.scores(store.club.id, year)).valueOrNull;
      expect(computed, demo);
    }
  });

  test('current year leaves out the officers and the inactive member', () async {
    final result = await ids(current);

    expect(result, isNot(contains(store.members[0].id)));
    expect(result, isNot(contains(store.members[1].id)));
    expect(result, isNot(contains(store.members[12].id)));
    expect(result, contains(store.members[4].id));
  });

  test('previous year leaves out members 2 and 3', () async {
    final result = await ids(current.previous);

    expect(result, isNot(contains(store.members[2].id)));
    expect(result, isNot(contains(store.members[3].id)));
  });

  test('terms of the current year hold president and secretary', () async {
    final terms = (await ranking.terms(store.club.id, current)).valueOrNull!;

    expect(terms.map((t) => t.role), containsAll([ClubRole.president, ClubRole.secretary]));
  });

  test('transfer overwrites the term and the old president competes again', () async {
    final access = store.accesses.firstWhere((a) => a.role == ClubRole.president);
    final oldId = access.memberId;
    final newId = store.members[5].id;

    await DemoClubAccessRepository(store).transfer(accessId: access.id, memberId: newId, authUserId: 'u-new');

    final terms = (await ranking.terms(store.club.id, current)).valueOrNull!;
    expect(terms.firstWhere((t) => t.role == ClubRole.president).memberId, newId);
    expect(await ids(current), contains(oldId));
  });

  test('statement of an unknown member is NotFound', () async {
    final result = await compute.statement('missing', current);

    expect(result.failureOrNull, isA<NotFound>());
  });
}
