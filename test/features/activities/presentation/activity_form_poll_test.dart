import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../helpers/activity_poll_fakes.dart';
import '../../../helpers/feedback_finders.dart';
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
  timeZone: ClubTimeZone.portoVelho,
);

const _types = [ActivityType(id: 't1', clubId: 'c1', name: 'Jantar', defaultPoints: 10)];

const _members = [Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa')];

const _openFormKey = Key('test-open-form');

/// Tall enough to lay out the whole form without scrolling.
const _tallScreen = Size(360, 2400);

const _deadlineMessage = 'Informe a data e a hora do prazo da enquete.';

final _dinnerDate = DateTime(2026, 12, 20);

Activity _dinner() => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Jantar',
  name: 'Jantar de Natal',
  startDate: _dinnerDate,
  endDate: _dinnerDate,
  points: 10,
);

/// Counts the activity writes; every method not used here throws.
class _PollFormActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  int createWithDateRangeCalls = 0;
  int updateWithDateRangeCalls = 0;
  ({DateTime startDate, DateTime endDate})? lastRange;
  String? lastUpdatedId;

  /// Null answers the creation with a success.
  Result<Activity>? createResult;

  /// Activities already stored, searched by the duplicate warning.
  List<Activity> stored = const [];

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
    lastRange = (startDate: startDate, endDate: endDate);
    return createResult ?? Result<Activity>.success(_dinner());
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
    lastUpdatedId = id;
    lastRange = (startDate: startDate, endDate: endDate);
    return Result<Activity>.success(_dinner());
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result<void>.success(null);

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async =>
      Result<List<Activity>>.success(stored);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

ProviderContainer _container(_PollFormActivityRepository repository, FakeActivityPollRepository polls) =>
    ProviderContainer(
      retry: (count, error) => null,
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 12, 1, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        offeredActivityTypesProvider('c1').overrideWith((ref) async => _types),
        activeMembersProvider('c1').overrideWith((ref) async => _members),
        globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
        activityByIdProvider('a1').overrideWith((ref) async => _dinner()),
        activityAttendanceProvider('a1').overrideWith((ref) async => const <String>{}),
        for (final year in const [LionsYear(2025), LionsYear(2026)])
          yearStatusProvider('c1', year).overrideWith((ref) async => YearStatus.open(year)),
        activityRepositoryProvider.overrideWithValue(repository),
        saveActivityProvider.overrideWithValue(SaveActivity(repository)),
        activityPollRepositoryProvider.overrideWithValue(polls),
      ],
    );

/// Opens the form on top of a host screen, so that leaving it after saving is observable.
Future<void> _openForm(
  WidgetTester tester,
  ProviderContainer container, {
  String? activityId,
  Size size = const Size(360, 780),
}) async {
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
    size: size,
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

/// Picks [hour]:[minute] through the typing mode of the time picker of the poll deadline.
Future<void> _pickTime(WidgetTester tester, int hour, int minute) async {
  await _tap(tester, ActivityFormKeys.pollDeadlineTimeField);
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final inputs = find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField));
  await tester.enterText(inputs.first, '$hour'.padLeft(2, '0'));
  await tester.enterText(inputs.last, '$minute'.padLeft(2, '0'));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _fillDinner(WidgetTester tester) async {
  await _typeName(tester, 'Jantar de Natal');
  await _pickDate(tester, ActivityFormKeys.startDateField, _dinnerDate);
}

Future<void> _fillDinnerWithPoll(WidgetTester tester, {required DateTime deadlineDate, required int hour}) async {
  await _fillDinner(tester);
  await _tap(tester, ActivityFormKeys.pollSwitch);
  await _pickDate(tester, ActivityFormKeys.pollDeadlineDateField, deadlineDate);
  await _pickTime(tester, hour, 0);
}

Finder _inField(Key field, String text) => find.descendant(of: find.byKey(field), matching: find.text(text));

String? _errorOf(WidgetTester tester, Key field) => tester
    .widget<InputDecorator>(find.ancestor(of: find.byKey(field), matching: find.byType(InputDecorator)).first)
    .decoration
    .errorText;

bool _switchValue(WidgetTester tester) => tester
    .widget<Switch>(find.descendant(of: find.byKey(ActivityFormKeys.pollSwitch), matching: find.byType(Switch)))
    .value;

Finder _inBanner(String text) => find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(text));

/// Loads the Roboto shipped with the SDK. The square glyphs of the test font make the action row of the time
/// picker wrap and overflow at 360 px, which the real font does not.
Future<void> _loadRoboto() async {
  final fonts = Directory('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
  final loader = FontLoader('Roboto');
  for (final file in fonts.listSync().whereType<File>()) {
    if (file.uri.pathSegments.last.toLowerCase().startsWith('roboto-')) {
      loader.addFont(file.readAsBytes().then(ByteData.sublistView));
    }
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);

  // REQ-058: dinner on 20/12 with a poll and a deadline on 19/12 at 18h00: 1 activity with a poll
  testWidgets('should save the activity and its poll when the deadline is 19/12 at 18h00', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);

    expect(S.activityHasPoll, 'Este evento tem enquete');
    expect(_inField(ActivityFormKeys.pollDeadlineDateField, '19/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.pollDeadlineTimeField, '18h00'), findsOneWidget);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: _dinnerDate, endDate: _dinnerDate));
    // The club is in Rondônia (UTC-4).
    expect(polls.created, [(clubId: 'c1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22))]);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: dinner on 20/12 with a poll and a blank deadline: 0 activities saved, poll deadline warning
  testWidgets('should not save and show the deadline error when the deadline is blank', (tester) async {
    // A stored duplicate makes sure the deadline is checked before the duplicate warning.
    final repository = _PollFormActivityRepository()..stored = [_dinner()];
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinner(tester);
    await _tap(tester, ActivityFormKeys.pollSwitch);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 0);
    expect(polls.created, isEmpty);
    expect(confirmDialogFinder, findsNothing);
    expect(S.pollDeadlineMissing, _deadlineMessage);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineDateField), _deadlineMessage);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineTimeField), isNull);
    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  // REQ-058: with a poll, only the deadline date 19/12 and no time: nothing is saved
  testWidgets('should not save when the deadline time is missing', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinner(tester);
    await _tap(tester, ActivityFormKeys.pollSwitch);
    await _pickDate(tester, ActivityFormKeys.pollDeadlineDateField, DateTime(2026, 12, 19));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 0);
    expect(polls.created, isEmpty);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineTimeField), _deadlineMessage);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineDateField), isNull);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  // REQ-058: the deadline warning goes away when the time is picked
  testWidgets('should clear the deadline error when a time is picked', (tester) async {
    await _openForm(tester, _container(_PollFormActivityRepository(), FakeActivityPollRepository()));

    await _fillDinner(tester);
    await _tap(tester, ActivityFormKeys.pollSwitch);
    await _pickDate(tester, ActivityFormKeys.pollDeadlineDateField, DateTime(2026, 12, 19));
    await _tap(tester, ActivityFormKeys.saveButton);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineTimeField), _deadlineMessage);

    await _pickTime(tester, 18, 0);

    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineTimeField), isNull);
    expect(_errorOf(tester, ActivityFormKeys.pollDeadlineDateField), isNull);
    expect(find.text(_deadlineMessage), findsNothing);
  });

  // REQ-058: dinner on 20/12 with a poll and a deadline on 21/12 at 10h00, after the activity: 1 activity saved
  testWidgets('should accept a deadline after the activity', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 21), hour: 10);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, [(clubId: 'c1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 21, 14))]);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: regular meeting on 05/08 without a poll: 1 activity saved, 0 polls
  testWidgets('should save without a poll when the switch is untouched', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _typeName(tester, 'Reunião ordinária');
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 8, 5));
    await tester.ensureVisible(find.byKey(ActivityFormKeys.pollSwitch));
    await tester.pumpAndSettle();

    expect(_switchValue(tester), isFalse);
    expect(find.byKey(ActivityFormKeys.pollDeadlineDateField, skipOffstage: false), findsNothing);
    expect(find.byKey(ActivityFormKeys.pollDeadlineTimeField, skipOffstage: false), findsNothing);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)));
    expect(polls.created, isEmpty);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: the poll is turned on, gets a deadline and is turned off before saving: 1 activity, 0 polls
  testWidgets('should save without a poll when the switch is turned off again', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);
    await _tap(tester, ActivityFormKeys.pollSwitch);

    expect(find.byKey(ActivityFormKeys.pollDeadlineDateField, skipOffstage: false), findsNothing);
    expect(find.byKey(ActivityFormKeys.pollDeadlineTimeField, skipOffstage: false), findsNothing);

    // Turning it on again brings the chosen deadline back.
    await _tap(tester, ActivityFormKeys.pollSwitch);
    expect(_inField(ActivityFormKeys.pollDeadlineDateField, '19/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.pollDeadlineTimeField, '18h00'), findsOneWidget);
    await _tap(tester, ActivityFormKeys.pollSwitch);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, isEmpty);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: the poll is chosen when the activity is registered, so editing does not offer it
  testWidgets('should not offer the poll when editing', (tester) async {
    await _openForm(
      tester,
      _container(_PollFormActivityRepository(), FakeActivityPollRepository()),
      activityId: 'a1',
      size: _tallScreen,
    );

    expect(find.byKey(ActivityFormKeys.endDateField), findsOneWidget);
    expect(find.byKey(ActivityFormKeys.pollSwitch, skipOffstage: false), findsNothing);
    expect(find.byKey(ActivityFormKeys.pollDeadlineDateField, skipOffstage: false), findsNothing);
    expect(find.byKey(ActivityFormKeys.pollDeadlineTimeField, skipOffstage: false), findsNothing);
  });

  // REQ-058: a double tap on save with a poll writes 1 activity and 1 poll
  testWidgets('should create one activity and one poll on a double tap', (tester) async {
    final repository = _PollFormActivityRepository();
    final held = Completer<Result<ActivityPoll>>();
    final polls = FakeActivityPollRepository()..held = held;
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, hasLength(1));
    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(CircularProgressIndicator)),
      findsOneWidget,
    );
    expect(find.byType(ActivityFormPage), findsOneWidget);

    held.complete(
      Result.success(ActivityPoll(id: 'poll-1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22))),
    );
    await tester.pumpAndSettle();

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, hasLength(1));
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: the poll fails after the activity is saved: the form stays open, intact, with the error
  testWidgets('should keep the form and show the error when the poll is not saved', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository()..createResult = const Result<ActivityPoll>.failure(NetworkFailure());
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, hasLength(1));
    expect(_inBanner(const NetworkFailure().message), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsOneWidget);
    expect(_switchValue(tester), isTrue);
    expect(_inField(ActivityFormKeys.startDateField, '20/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.pollDeadlineDateField, '19/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.pollDeadlineTimeField, '18h00'), findsOneWidget);
    expect(find.text('Jantar de Natal', skipOffstage: false), findsOneWidget);
  });

  // REQ-058: sending again after the poll failed updates the saved activity and creates the poll
  testWidgets('should update the saved activity and create the poll on retry', (tester) async {
    final repository = _PollFormActivityRepository();
    final polls = FakeActivityPollRepository()..createResult = const Result<ActivityPoll>.failure(NetworkFailure());
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);
    await _tap(tester, ActivityFormKeys.saveButton);

    // The saved activity is now found by the duplicate search.
    repository.stored = [_dinner()];
    polls.createResult = null;
    // The error banner sits inside the bar: the center of the whole bar is no longer the button.
    await _tap(tester, SubmitBarKeys.submit);

    expect(confirmDialogFinder, findsNothing);
    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.lastUpdatedId, 'a1');
    expect(polls.created, hasLength(2));
    expect(polls.created.last, (clubId: 'c1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22)));
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-058: when the activity with a poll is not saved, no poll is created
  testWidgets('should not create the poll when the activity fails', (tester) async {
    final repository = _PollFormActivityRepository()..createResult = const Result<Activity>.failure(NetworkFailure());
    final polls = FakeActivityPollRepository();
    await _openForm(tester, _container(repository, polls));

    await _fillDinnerWithPoll(tester, deadlineDate: DateTime(2026, 12, 19), hour: 18);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(polls.created, isEmpty);
    expect(_inBanner(const NetworkFailure().message), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  // REQ-058: the poll section enters in the cascade and its deadline fields open animated
  testWidgets('should enter the poll section in the cascade', (tester) async {
    await _openForm(
      tester,
      _container(_PollFormActivityRepository(), FakeActivityPollRepository()),
      size: _tallScreen,
    );

    expect(
      find.ancestor(of: find.byKey(ActivityFormKeys.pollSwitch), matching: find.byType(StaggeredEntrance)),
      findsOneWidget,
    );

    await _tap(tester, ActivityFormKeys.pollSwitch);

    for (final key in [ActivityFormKeys.pollDeadlineDateField, ActivityFormKeys.pollDeadlineTimeField]) {
      expect(find.ancestor(of: find.byKey(key), matching: find.byType(AnimatedSize)), findsWidgets);
    }
    for (final key in [
      ActivityFormKeys.pollSwitch,
      ActivityFormKeys.pollDeadlineDateField,
      ActivityFormKeys.pollDeadlineTimeField,
    ]) {
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: find.byKey(key), matching: find.byType(FadeTransition)),
      );
      expect(fades.every((fade) => fade.opacity.value == 1), isTrue, reason: '$key should be fully opaque');
    }
  });
}
