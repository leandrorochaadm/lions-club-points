import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

void main() {
  late DemoStore store;
  late DemoActivityTypeRepository repository;

  setUp(() {
    store = DemoStore.seed(DateTime(2026, 12, 4));
    repository = DemoActivityTypeRepository(store);
  });

  Future<List<ActivityType>> allTypes() async =>
      (await repository.list(store.club.id, onlyOffered: false)).valueOrNull!;

  // REQ-082: the demo repository writes the flag Conta na sequência
  test('should implement ActivityTypeStreakWriter', () {
    expect(repository, isA<ActivityTypeStreakWriter>());
  });

  // REQ-082: new club with the default types: 1 type with the flag ('Reunião ordinária')
  test('should seed only Reunião ordinária with the flag', () async {
    final marked = (await allTypes()).where((type) => type.countsForStreak).map((type) => type.name);

    expect(marked, ['Reunião ordinária']);
  });

  // REQ-082: the board marks 'Campanha comunitária': 1 more type with the flag
  test('should mark a type', () async {
    final campaign = (await allTypes()).singleWhere((type) => type.name == 'Campanha comunitária');

    final result = await repository.setCountsForStreak(id: campaign.id, value: true);

    expect(result, isA<Success<void>>());
    final marked = (await allTypes()).where((type) => type.countsForStreak).map((type) => type.name).toSet();
    expect(marked, {'Reunião ordinária', 'Campanha comunitária'});
  });

  // REQ-082: the board unmarks 'Reunião ordinária': 0 types with the flag
  test('should unmark a type', () async {
    final meeting = (await allTypes()).singleWhere((type) => type.name == 'Reunião ordinária');

    await repository.setCountsForStreak(id: meeting.id, value: false);

    expect((await allTypes()).where((type) => type.countsForStreak), isEmpty);
  });
}
