import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
  timeZone: ClubTimeZone.portoVelho,
);

const _warning = 'Já existe um evento desse tipo neste dia';
const _confirmLabel = 'Salvar mesmo assim';
const _backLabel = 'Voltar';
const _doneMessage = 'Reunião de hoje cadastrada';

const _types = [ActivityType(id: 't-ro', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10)];

final _august5 = DateTime(2026, 8, 5);

Activity _meeting({required String id, DateTime? canceledAt}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: 't-ro',
  typeName: 'Reunião ordinária',
  name: 'Reunião ordinária',
  startDate: _august5,
  points: 10,
  canceledAt: canceledAt,
);

class _FakeAuth implements AuthRepository {
  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _SpyActivityTypeRepository implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async =>
      const Result.success(_types);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({List<Activity> activities = const [], this.listFailure, this.heldList})
    : activities = [...activities];

  final List<Activity> activities;
  final Failure? listFailure;

  /// While set, `listByYear` only answers after it completes.
  final Completer<void>? heldList;

  final createdDates = <DateTime>[];

  int get activitiesOnAugust5 => activities.where((activity) => activity.startDate == _august5).length;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async {
    await heldList?.future;
    if (listFailure case final failure?) return Result.failure(failure);
    return Result.success([
      for (final activity in activities)
        if (activity.lionsYear == year) activity,
    ]);
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    createdDates.add(date);
    final created = Activity(
      id: 'new-${createdDates.length}',
      clubId: clubId,
      activityTypeId: activityTypeId,
      typeName: name,
      name: name,
      startDate: date,
      points: points,
    );
    activities.add(created);
    return Result.success(created);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _container(_SpyActivityRepository activities) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    // 05/08 at 21h05 in Rondônia, already 06/08 in UTC.
    nowProvider.overrideWithValue(DateTime.utc(2026, 8, 6, 1, 5)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubYearsProvider(_club.id).overrideWith((ref) async => const [_year]),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: const [MemberScore(memberId: 'm1', fullName: 'Maria Silva', points: 120, participations: 12)],
        status: YearStatus.open(_year),
        hasActivity: true,
      ),
    ),
    activityTypeRepositoryProvider.overrideWithValue(_SpyActivityTypeRepository()),
    activityRepositoryProvider.overrideWithValue(activities),
  ],
);

final _button = find.byKey(RankingKeys.newMeetingButton);
final _sheet = find.byKey(RankingKeys.meetingTypeSheet);

bool _isButtonEnabled(WidgetTester tester) => tester.widget<ButtonStyleButton>(_button).enabled;

/// The progress indicator of the locked button never settles, so `pumpAndSettle`
/// cannot be used while the meeting is being created.
Future<void> _pumpWhileCreating(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _chooseOrdinaryMeeting(WidgetTester tester, _SpyActivityRepository activities) async {
  await pumpApp(tester, const ClubRankingPage(), container: _container(activities));
  await tester.pumpAndSettle();
  await tester.tap(_button);
  await _pumpWhileCreating(tester);
  await tester.tap(find.byKey(RankingKeys.meetingTypeOption('t-ro')));
  await _pumpWhileCreating(tester);
}

Future<void> _tapInDialog(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(label)));
  await tester.pumpAndSettle();
}

void _expectOneWarning() {
  expect(find.byType(AlertDialog), findsOneWidget);
  expect(find.text(_warning), findsOneWidget);
}

void main() {
  /// Chooses the meeting type and expects it to be created without asking anything.
  Future<void> createWithoutWarning(WidgetTester tester, _SpyActivityRepository activities) async {
    await _chooseOrdinaryMeeting(tester, activities);
    await tester.pumpAndSettle();

    expect(find.text(_warning), findsNothing);
    expect(activities.createdDates, [_august5]);
    expect(find.text(_doneMessage), findsOneWidget);
  }

  // REQ-056: "Reunião ordinária" of 05/08 registered, another person taps "Nova reunião" at 21h05 with the same type
  // and gives up: 1 warning, 1 activity on 05/08
  testWidgets('should not create the meeting when the board backs out of the duplicate warning', (tester) async {
    final activities = _SpyActivityRepository(activities: [_meeting(id: 'a1')]);

    await _chooseOrdinaryMeeting(tester, activities);

    _expectOneWarning();
    expect(find.text(_confirmLabel), findsOneWidget);
    expect(activities.createdDates, isEmpty);

    await _tapInDialog(tester, _backLabel);

    expect(activities.createdDates, isEmpty);
    expect(activities.activitiesOnAugust5, 1);
    expect(find.byType(ClubRankingPage), findsOneWidget);
    expect(find.text(_doneMessage), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(_isButtonEnabled(tester), isTrue);
  });

  // REQ-056: two meetings of the same type on the same day and the board confirms: 1 warning, 2 activities on 05/08
  testWidgets('should create the meeting when the board confirms the duplicate warning', (tester) async {
    final activities = _SpyActivityRepository(activities: [_meeting(id: 'a1')]);

    await _chooseOrdinaryMeeting(tester, activities);

    _expectOneWarning();
    await _tapInDialog(tester, _confirmLabel);

    expect(find.byType(AlertDialog), findsNothing);
    expect(activities.createdDates, [_august5]);
    expect(activities.activitiesOnAugust5, 2);
    expect(find.text(_doneMessage), findsOneWidget);
    expect(_isButtonEnabled(tester), isTrue);
  });

  // REQ-056: a canceled "Reunião ordinária" on 05/08 and a new one on 05/08: no warning, 1 activity saved
  testWidgets('should create without warning when the same-day meeting is canceled', (tester) async {
    await createWithoutWarning(
      tester,
      _SpyActivityRepository(
        activities: [_meeting(id: 'a1', canceledAt: DateTime(2026, 8, 1))],
      ),
    );
  });

  // REQ-056: without internet for the search, the meeting is created without warning
  testWidgets('should create without warning when the duplicate check fails', (tester) async {
    await createWithoutWarning(tester, _SpyActivityRepository(listFailure: const NetworkFailure()));
  });

  // REQ-056: a double tap on "Nova reunião" while searching keeps the button locked
  testWidgets('should keep the button locked while checking for duplicates', (tester) async {
    final held = Completer<void>();
    final activities = _SpyActivityRepository(
      activities: [_meeting(id: 'a1')],
      heldList: held,
    );

    await _chooseOrdinaryMeeting(tester, activities);
    await tester.tap(_button, warnIfMissed: false);
    await _pumpWhileCreating(tester);

    expect(_sheet, findsNothing);
    expect(_isButtonEnabled(tester), isFalse);
    expect(find.descendant(of: _button, matching: find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(activities.createdDates, isEmpty);

    held.complete();
    await _pumpWhileCreating(tester);

    _expectOneWarning();
    expect(_isButtonEnabled(tester), isFalse);

    await _tapInDialog(tester, _backLabel);

    expect(activities.createdDates, isEmpty);
    expect(_isButtonEnabled(tester), isTrue);
  });
}
