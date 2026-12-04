import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/start_quick_meeting.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:mocktail/mocktail.dart';

class _MockActivityRepository extends Mock implements ActivityRepository {}

class _MockActivityTypeRepository extends Mock implements ActivityTypeRepository {}

const _ordinaryMeeting = ActivityType(id: 't-ro', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10);

Activity _activity() => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't-ro',
  typeName: 'Reunião ordinária',
  name: 'Reunião ordinária',
  startDate: DateTime(2026, 8, 5),
  points: 10,
);

void main() {
  late _MockActivityTypeRepository types;
  late _MockActivityRepository activities;
  late StartQuickMeeting startQuickMeeting;

  setUpAll(() => registerFallbackValue(DateTime(2026, 7)));

  setUp(() {
    types = _MockActivityTypeRepository();
    activities = _MockActivityRepository();
    startQuickMeeting = StartQuickMeeting(types, activities);
  });

  void stubCreate(Result<Activity> result) {
    when(
      () => activities.create(
        clubId: any(named: 'clubId'),
        activityTypeId: any(named: 'activityTypeId'),
        name: any(named: 'name'),
        date: any(named: 'date'),
        points: any(named: 'points'),
      ),
    ).thenAnswer((_) async => result);
  }

  Future<Result<Activity>> createAt(DateTime now, ClubTimeZone timeZone) =>
      startQuickMeeting.forType(clubId: 'c1', type: _ordinaryMeeting, now: now, timeZone: timeZone);

  void verifyCreatedOn(DateTime date) {
    verify(
      () => activities.create(
        clubId: 'c1',
        activityTypeId: 't-ro',
        name: 'Reunião ordinária',
        date: date,
        points: 10,
      ),
    ).called(1);
  }

  group('forType', () {
    // REQ-060: the board taps "Nova reunião" on 05/08 and picks "Reunião ordinária": 1 activity on 05/08
    test('should create the activity on the club day with the chosen type', () async {
      stubCreate(Result.success(_activity()));

      final result = await createAt(DateTime.utc(2026, 8, 5, 15), ClubTimeZone.portoVelho);

      expect(result.isSuccess, isTrue);
      verifyCreatedOn(DateTime(2026, 8, 5));
      verifyNoMoreInteractions(activities);
      verifyZeroInteractions(types);
    });

    // REQ-073: at 23h30 of Brasília on 05/08, a club in Rondônia registers the activity on 05/08
    test('should use the club day at 23h30 of Brasília', () async {
      stubCreate(Result.success(_activity()));

      await createAt(DateTime.utc(2026, 8, 6, 2, 30), ClubTimeZone.portoVelho);

      verifyCreatedOn(DateTime(2026, 8, 5));
    });

    // REQ-073: at 0h30 of 06/08 in Brasília it is still 05/08 in Rondônia
    test('should use 05/08 in Rondônia at 0h30 of 06/08 in Brasília', () async {
      stubCreate(Result.success(_activity()));
      final now = DateTime.utc(2026, 8, 6, 3, 30);

      await createAt(now, ClubTimeZone.portoVelho);
      verifyCreatedOn(DateTime(2026, 8, 5));

      await createAt(now, ClubTimeZone.saoPaulo);
      verifyCreatedOn(DateTime(2026, 8, 6));
    });

    test('should return the repository failure', () async {
      const failure = NetworkFailure();
      stubCreate(const Result.failure(failure));

      final result = await createAt(DateTime.utc(2026, 8, 5, 15), ClubTimeZone.portoVelho);

      expect(result.failureOrNull, same(failure));
    });
  });

  group('offeredTypes', () {
    test('should list only offered types in alphabetical order', () async {
      when(() => types.list('c1')).thenAnswer(
        (_) async => Result.success([
          _ordinaryMeeting,
          const ActivityType(id: 't-ca', clubId: 'c1', name: 'campanha', defaultPoints: 15),
          ActivityType(id: 't-ar', clubId: 'c1', name: 'Arquivado', defaultPoints: 5, archivedAt: DateTime(2026, 7)),
        ]),
      );

      final result = await startQuickMeeting.offeredTypes('c1');

      expect(result.valueOrNull?.map((type) => type.name), ['campanha', 'Reunião ordinária']);
    });

    test('should refuse when the club offers no type', () async {
      when(() => types.list('c1')).thenAnswer(
        (_) async => Result.success([
          ActivityType(id: 't-ar', clubId: 'c1', name: 'Arquivado', defaultPoints: 5, archivedAt: DateTime(2026, 7)),
        ]),
      );

      final result = await startQuickMeeting.offeredTypes('c1');

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(result.failureOrNull?.message, S.quickMeetingNoType);
      expect(S.quickMeetingNoType, 'Cadastre um tipo de participação antes de criar a reunião.');
      verifyZeroInteractions(activities);
    });

    test('should return the failure when the types cannot be read', () async {
      const failure = NetworkFailure();
      when(() => types.list('c1')).thenAnswer((_) async => const Result.failure(failure));

      final result = await startQuickMeeting.offeredTypes('c1');

      expect(result.failureOrNull, same(failure));
      verifyZeroInteractions(activities);
    });
  });
}
