import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/find_duplicate_activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';

class _SpyActivityRepository implements ActivityRepository {
  final readYears = <LionsYear>[];

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async {
    readYears.add(year);
    return const Result.success([]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

void main() {
  test('should build FindDuplicateActivity from the activity repository', () async {
    final repository = _SpyActivityRepository();
    final container = ProviderContainer(overrides: [activityRepositoryProvider.overrideWithValue(repository)]);
    addTearDown(container.dispose);

    final findDuplicate = container.read(findDuplicateActivityProvider);
    await findDuplicate(
      clubId: 'c1',
      activityTypeId: 't-ro',
      startDate: DateTime(2026, 8, 5),
      endDate: DateTime(2026, 8, 5),
    );

    expect(findDuplicate, isA<FindDuplicateActivity>());
    expect(repository.readYears, [const LionsYear(2026)]);
  });
}
