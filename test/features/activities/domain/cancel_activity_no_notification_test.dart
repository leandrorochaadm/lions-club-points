import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:mocktail/mocktail.dart';

class _MockActivityRepository extends Mock implements ActivityRepository {}

final Activity _dinner = Activity(
  id: 'a-dinner',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Confraternização',
  name: 'Jantar de confraternização',
  startDate: DateTime(2026, 12, 20),
  points: 10,
);

void main() {
  group('CancelActivity without notices', () {
    // REQ-066: the dinner of 12/20 is canceled: 0 notices on the phone
    test('should only read and cancel the activity, with nothing to notify', () async {
      // The use case takes the activity repository only: there is no notifier to inject.
      final repository = _MockActivityRepository();
      when(() => repository.byId('a-dinner')).thenAnswer((_) async => Result.success(_dinner));
      when(() => repository.cancel('a-dinner')).thenAnswer((_) async => const Result<void>.success(null));

      final result = await CancelActivity(repository)('a-dinner');

      expect(result.isSuccess, isTrue);
      verify(() => repository.byId('a-dinner')).called(1);
      verify(() => repository.cancel('a-dinner')).called(1);
      verifyNoMoreInteractions(repository);
    });
  });
}
