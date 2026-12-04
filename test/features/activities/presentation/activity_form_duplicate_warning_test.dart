import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/activity_poll_fakes.dart';
import '../../../helpers/pump_app.dart';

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
);

const _campaignType = ActivityType(id: 't-ca', clubId: 'c1', name: 'Campanha', defaultPoints: 10);
const _meetingType = ActivityType(id: 't-ro', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10);

const _members = [Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa')];

const _warning = 'Já existe um evento desse tipo neste dia';
const _confirmLabel = 'Salvar mesmo assim';
const _backLabel = 'Voltar';

const _openFormKey = Key('test-open-form');

Activity _activity({
  required String id,
  required ActivityType type,
  required DateTime date,
  DateTime? canceledAt,
}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: type.id,
  typeName: type.name,
  name: type.name,
  startDate: date,
  points: type.defaultPoints,
  canceledAt: canceledAt,
);

/// Lists the activities of the scenario and records the date range writes.
class _DuplicateActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  _DuplicateActivityRepository({this.activities = const [], this.listFailure, this.heldList});

  final List<Activity> activities;
  final Failure? listFailure;

  /// While set, `listByYear` only answers after it completes.
  final Completer<void>? heldList;

  int listCalls = 0;
  int createWithDateRangeCalls = 0;
  int updateWithDateRangeCalls = 0;
  ({DateTime startDate, DateTime endDate})? lastRange;

  int get writes => createWithDateRangeCalls + updateWithDateRangeCalls;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async {
    listCalls++;
    await heldList?.future;
    if (listFailure case final failure?) return Result.failure(failure);
    return Result.success([
      for (final activity in activities)
        if (activity.lionsYear == year) activity,
    ]);
  }

  Result<Activity> _saved(DateTime startDate, DateTime endDate) {
    lastRange = (startDate: startDate, endDate: endDate);
    return Result.success(_activity(id: 'saved', type: _meetingType, date: startDate));
  }

  @override
  Future<Result<Activity>> createWithDateRange({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    createWithDateRangeCalls++;
    return _saved(startDate, endDate);
  }

  @override
  Future<Result<Activity>> updateWithDateRange({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    updateWithDateRangeCalls++;
    return _saved(startDate, endDate);
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

/// The first of [types] is the one preselected on a new activity.
ProviderContainer _container(
  _DuplicateActivityRepository repository, {
  List<ActivityType> types = const [_meetingType, _campaignType],
  DateTime? now,
  Activity? edited,
}) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(now ?? DateTime(2026, 8, 5)),
    currentClubProvider.overrideWith((ref) async => _club),
    offeredActivityTypesProvider('c1').overrideWith((ref) async => types),
    activeMembersProvider('c1').overrideWith((ref) async => _members),
    globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
    if (edited != null) ...[
      activityByIdProvider(edited.id).overrideWith((ref) async => edited),
      activityAttendanceProvider(edited.id).overrideWith((ref) async => const <String>{}),
    ],
    for (final year in const [LionsYear(2025), LionsYear(2026)])
      yearStatusProvider('c1', year).overrideWith((ref) async => YearStatus.open(year)),
    activityRepositoryProvider.overrideWithValue(repository),
    saveActivityProvider.overrideWithValue(SaveActivity(repository)),
    activityPollRepositoryProvider.overrideWithValue(FakeActivityPollRepository()),
  ],
);

/// Opens the form on top of a host screen, so that leaving it after saving is observable.
Future<void> _openForm(WidgetTester tester, ProviderContainer container, {String? activityId}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            key: _openFormKey,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (context) => ActivityFormPage(activityId: activityId)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
    container: container,
  );
  await tester.tap(find.byKey(_openFormKey));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _typeName(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.byKey(ActivityFormKeys.nameField));
  await tester.enterText(find.byKey(ActivityFormKeys.nameField), name);
  await tester.pumpAndSettle();
}

/// Picks [date] through the typing mode of the date picker opened by [field].
Future<void> _pickDate(WidgetTester tester, Key field, DateTime date) async {
  await _tap(tester, field);
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, Fmt.date(date));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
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
  final august5 = DateTime(2026, 8, 5);

  _DuplicateActivityRepository meetingAlreadyOnAugust5({Completer<void>? heldList}) => _DuplicateActivityRepository(
    activities: [_activity(id: 'a2', type: _meetingType, date: august5)],
    heldList: heldList,
  );

  /// Saves a new activity on 05/08 and expects it to be written without asking anything.
  Future<void> saveWithoutWarning(WidgetTester tester, _DuplicateActivityRepository repository) async {
    await _openForm(tester, _container(repository));

    await _typeName(tester, 'Reunião de agosto');
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(find.text(_warning), findsNothing);
    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: august5, endDate: august5));
    expect(find.byType(ActivityFormPage), findsNothing);
  }

  // REQ-056: a new "Campanha" from 20/12 to 22/12 with another "Campanha" on 21/12 saves nothing without confirmation
  testWidgets('should not save a campaign overlapping another one until the board confirms', (tester) async {
    final repository = _DuplicateActivityRepository(
      activities: [_activity(id: 'a2', type: _campaignType, date: DateTime(2026, 12, 21))],
    );
    await _openForm(
      tester,
      _container(repository, types: const [_campaignType, _meetingType], now: DateTime(2026, 9, 10)),
    );

    await _typeName(tester, 'Campanha do agasalho');
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);

    _expectOneWarning();
    expect(find.text(_confirmLabel), findsOneWidget);
    expect(find.text(_backLabel), findsOneWidget);
    expect(repository.writes, 0);

    await _tapInDialog(tester, _backLabel);

    expect(repository.writes, 0);
    expect(find.byType(ActivityFormPage), findsOneWidget);
    expect(find.text('Campanha do agasalho'), findsOneWidget);
    expect(find.text('20/12/2026'), findsOneWidget);
    expect(find.text('22/12/2026'), findsOneWidget);
  });

  // REQ-056: moving the "Reunião ordinária" from 04/08 to 05/08, with another one on 05/08, saves only on confirmation
  testWidgets('should update the date only after confirming the duplicate warning', (tester) async {
    final edited = _activity(id: 'a1', type: _meetingType, date: DateTime(2026, 8, 4));
    final repository = _DuplicateActivityRepository(
      activities: [
        edited,
        _activity(id: 'a2', type: _meetingType, date: august5),
      ],
    );
    await _openForm(tester, _container(repository, edited: edited), activityId: 'a1');

    await _pickDate(tester, ActivityFormKeys.startDateField, august5);
    await _tap(tester, ActivityFormKeys.saveButton);

    _expectOneWarning();
    await _tapInDialog(tester, _backLabel);

    expect(repository.updateWithDateRangeCalls, 0);
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await _tap(tester, ActivityFormKeys.saveButton);
    _expectOneWarning();
    await _tapInDialog(tester, _confirmLabel);

    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.createWithDateRangeCalls, 0);
    expect(repository.lastRange, (startDate: august5, endDate: august5));
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-056: a canceled "Reunião ordinária" on 05/08 and a new one on 05/08: no warning, 1 activity saved
  testWidgets('should save without warning when the same-day activity is canceled', (tester) async {
    await saveWithoutWarning(
      tester,
      _DuplicateActivityRepository(
        activities: [_activity(id: 'a2', type: _meetingType, date: august5, canceledAt: DateTime(2026, 8, 1))],
      ),
    );
  });

  // REQ-056: a "Campanha" on 05/08 and a new "Reunião ordinária" on 05/08: no warning, 1 activity saved
  testWidgets('should save without warning when the same-day activity has another type', (tester) async {
    await saveWithoutWarning(
      tester,
      _DuplicateActivityRepository(
        activities: [_activity(id: 'a2', type: _campaignType, date: august5)],
      ),
    );
  });

  // REQ-056: editing only the name, with a duplicate already there, saves without warning
  testWidgets('should save a name change without warning', (tester) async {
    final edited = _activity(id: 'a1', type: _meetingType, date: august5);
    final repository = _DuplicateActivityRepository(
      activities: [
        edited,
        _activity(id: 'a2', type: _meetingType, date: august5),
      ],
    );
    await _openForm(tester, _container(repository, edited: edited), activityId: 'a1');

    await _typeName(tester, 'Reunião da diretoria');
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(find.text(_warning), findsNothing);
    expect(repository.listCalls, 0);
    expect(repository.updateWithDateRangeCalls, 1);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-056: without internet for the search, the activity is saved without warning
  testWidgets('should save without warning when the duplicate check fails', (tester) async {
    final repository = _DuplicateActivityRepository(listFailure: const NetworkFailure());

    await saveWithoutWarning(tester, repository);

    expect(repository.listCalls, 1);
  });

  // REQ-056: a double tap on save while searching runs 1 search and shows 1 warning
  testWidgets('should show one warning on double tap', (tester) async {
    final held = Completer<void>();
    final repository = meetingAlreadyOnAugust5(heldList: held);
    await _openForm(tester, _container(repository));

    await _typeName(tester, 'Reunião de agosto');
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit), warnIfMissed: false);
    await tester.pump();

    expect(repository.listCalls, 1);
    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(CircularProgressIndicator)),
      findsNothing,
    );

    held.complete();
    await tester.pumpAndSettle();

    _expectOneWarning();
    expect(repository.listCalls, 1);
    expect(repository.writes, 0);

    await _tapInDialog(tester, _confirmLabel);

    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.createWithDateRangeCalls, 1);
  });

  // REQ-056: dismissing the warning by tapping outside saves nothing
  testWidgets('should not save when the warning is dismissed', (tester) async {
    final repository = meetingAlreadyOnAugust5();
    await _openForm(tester, _container(repository));

    await _typeName(tester, 'Reunião de agosto');
    await _tap(tester, ActivityFormKeys.saveButton);
    _expectOneWarning();

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.writes, 0);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });
}
