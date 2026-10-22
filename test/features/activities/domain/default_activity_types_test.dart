import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/default_activity_types.dart';
import 'package:lions_club_points/features/activities/domain/usecases/start_quick_meeting.dart';

void main() {
  const all = DefaultActivityTypes.all;

  test('has 11 types and the contract names', () {
    final names = all.map((t) => t.name);
    expect(all, hasLength(11));
    expect(all.first.name, StartQuickMeeting.defaultTypeName);
    expect(names, contains('Evento do clube'));
    expect(names, contains('Campanha comunitária'));
  });

  test('points follow the expected order and are positive', () {
    expect(all.map((t) => t.points), [5, 3, 5, 20, 30, 30, 30, 40, 40, 50, 60]);
    expect(all.every((t) => t.points >= 1), isTrue);
  });

  test('names are unique and non-empty', () {
    final names = all.map((t) => t.name.trim()).toList();
    expect(names.every((n) => n.isNotEmpty), isTrue);
    expect(names.toSet(), hasLength(names.length));
  });

  test('descriptions are non-empty and at most 128 characters', () {
    for (final t in all) {
      expect(t.description.trim(), isNotEmpty, reason: t.name);
      expect(t.description.length, lessThanOrEqualTo(128), reason: t.name);
    }
  });

  test('leaves room under the offered cap', () {
    expect(all.length, lessThan(ActivityType.maxOfferedPerClub));
  });
}
