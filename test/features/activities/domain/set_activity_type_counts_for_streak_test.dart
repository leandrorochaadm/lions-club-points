import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/set_activity_type_counts_for_streak.dart';

/// Writer that records each change of the flag Conta na sequência.
class _FakeStreakWriter implements ActivityTypeStreakWriter {
  _FakeStreakWriter({this.failure});

  final Failure? failure;

  final List<(String, bool)> writes = [];

  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) async {
    writes.add((id, value));
    if (failure case final failure?) return Result<void>.failure(failure);
    return const Result<void>.success(null);
  }
}

void main() {
  // REQ-082: the board marks 'Campanha comunitária': 1 more type with the flag
  test('marks the type', () async {
    final writer = _FakeStreakWriter();

    final result = await SetActivityTypeCountsForStreak(writer)(id: 'campanha', value: true);

    expect(result, isA<Success<void>>());
    expect(writer.writes, [('campanha', true)]);
  });

  // REQ-082: the board unmarks 'Reunião ordinária': the type leaves the meeting streak
  test('unmarks the type', () async {
    final writer = _FakeStreakWriter();

    final result = await SetActivityTypeCountsForStreak(writer)(id: 'reuniao', value: false);

    expect(result, isA<Success<void>>());
    expect(writer.writes, [('reuniao', false)]);
  });

  // REQ-082: a failure while saving the flag comes back as it is
  test('passes the failure through', () async {
    final writer = _FakeStreakWriter(failure: const NetworkFailure());

    final result = await SetActivityTypeCountsForStreak(writer)(id: 'campanha', value: true);

    expect(result.failureOrNull, isA<NetworkFailure>());
  });
}
