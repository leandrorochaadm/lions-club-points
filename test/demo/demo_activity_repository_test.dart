import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

void main() {
  late DemoStore store;
  late DemoActivityRepository repository;

  setUp(() {
    store = DemoStore.seed(DateTime(2026, 12, 4));
    repository = DemoActivityRepository(store);
  });

  // REQ-051: the demo repository saves activities with a date range
  test('should implement ActivityDateRangeWriter', () {
    expect(repository, isA<ActivityDateRangeWriter>());
  });

  // REQ-051: a campaign from 12/20 to 12/22 is stored with 3 days
  test('should store both dates when creating', () async {
    final result = await repository.createWithDateRange(
      clubId: store.club.id,
      activityTypeId: store.activityTypes.first.id,
      name: 'Campanha do agasalho',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      points: 10,
    );

    final id = (result as Success<Activity>).value.id;
    final stored = store.activityById(id)!;
    expect(stored.startDate, DateTime(2026, 12, 20));
    expect(stored.endDate, DateTime(2026, 12, 22));
    expect(stored.days.length, 3);
  });

  // REQ-051: changing the dates keeps the cancellation and the attendance count
  test('should keep cancel and attendance when updating dates', () async {
    final typeId = store.activityTypes.first.id;
    final canceledAt = DateTime(2026, 12, 1);
    store.activities.add(
      Activity(
        id: 'range-1',
        clubId: store.club.id,
        activityTypeId: typeId,
        typeName: store.activityTypes.first.name,
        name: 'Campanha',
        startDate: DateTime(2026, 8, 5),
        endDate: DateTime(2026, 8, 5),
        points: 10,
        canceledAt: canceledAt,
        attendanceCount: 3,
      ),
    );
    // The store derives the attendance count from the marked members.
    store.attendance['range-1'] = {for (final member in store.members.take(3)) member.id};

    final result = await repository.updateWithDateRange(
      id: 'range-1',
      activityTypeId: typeId,
      name: 'Campanha',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      points: 10,
    );

    expect(result, isA<Success<Activity>>());
    final stored = store.activityById('range-1')!;
    expect(stored.startDate, DateTime(2026, 12, 20));
    expect(stored.endDate, DateTime(2026, 12, 22));
    expect(stored.canceledAt, canceledAt);
    expect(stored.attendanceCount, 3);
  });

  // REQ-051: the legacy create stores a single-day activity
  test('should create a one-day activity with the old create', () async {
    final result = await repository.create(
      clubId: store.club.id,
      activityTypeId: store.activityTypes.first.id,
      name: 'Reunião',
      date: DateTime(2026, 8, 5),
      points: 10,
    );

    final stored = store.activityById((result as Success<Activity>).value.id)!;
    expect(stored.startDate, DateTime(2026, 8, 5));
    expect(stored.endDate, stored.startDate);
  });
}
