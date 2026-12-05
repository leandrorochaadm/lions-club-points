import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

void main() {
  late DemoStore store;
  late PollResultRepository repository;

  setUp(() {
    store = DemoStore.seed(DateTime(2026, 12, 4));
    repository = DemoPollResultRepository(store);
  });

  // REQ-067: the demo result has 1 row per active member of the club, and nobody has answered yet
  test('should list every active member without response', () async {
    final result = await repository.ofActivity(store.activities.first.id);

    final entries = (result as Success<List<PollResultEntry>>).value;
    final active = store.members.where((member) => member.active);
    expect(entries.map((entry) => entry.memberId), unorderedEquals(active.map((member) => member.id)));
    expect(entries.map((entry) => entry.fullName), unorderedEquals(active.map((member) => member.fullName)));
    expect(entries.every((entry) => entry.response == null), isTrue);
  });

  // REQ-067: an inactive member is not in the result
  test('should leave inactive members out', () async {
    final inactive = store.members.where((member) => !member.active).map((member) => member.id);
    expect(inactive, isNotEmpty);

    final entries = (await repository.ofActivity(store.activities.first.id) as Success<List<PollResultEntry>>).value;

    for (final id in inactive) {
      expect(entries.map((entry) => entry.memberId), isNot(contains(id)));
    }
  });
}
