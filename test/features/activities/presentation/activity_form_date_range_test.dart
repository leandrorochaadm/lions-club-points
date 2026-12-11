import 'dart:async';

import 'package:flutter/material.dart';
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

const _types = [ActivityType(id: 't1', clubId: 'c1', name: 'Campanha', defaultPoints: 10)];

const _members = [Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa')];

const _openFormKey = Key('test-open-form');

Activity _threeDayActivity() => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: DateTime(2026, 12, 20),
  endDate: DateTime(2026, 12, 22),
  points: 10,
);

/// Records the date range writes; the single-date methods are not expected.
class _RangeActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  _RangeActivityRepository({this.failure, this.gated = false});

  final Failure? failure;
  final bool gated;

  int createWithDateRangeCalls = 0;
  int updateWithDateRangeCalls = 0;
  ({DateTime startDate, DateTime endDate})? lastRange;

  final _pending = Completer<void>();

  void release() => _pending.complete();

  Future<Result<Activity>> _handle(DateTime startDate, DateTime endDate) async {
    lastRange = (startDate: startDate, endDate: endDate);
    if (gated) await _pending.future;
    if (failure case final failure?) return Result<Activity>.failure(failure);
    return Result<Activity>.success(_threeDayActivity());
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
  }) {
    createWithDateRangeCalls++;
    return _handle(startDate, endDate);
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
  }) {
    updateWithDateRangeCalls++;
    return _handle(startDate, endDate);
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

ProviderContainer _container(
  _RangeActivityRepository repository, {
  DateTime? now,
  Set<LionsYear> closedYears = const {},
}) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(now ?? DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => _club),
    offeredActivityTypesProvider('c1').overrideWith((ref) async => _types),
    activeMembersProvider('c1').overrideWith((ref) async => _members),
    globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
    activityByIdProvider('a1').overrideWith((ref) async => _threeDayActivity()),
    activityAttendanceProvider('a1').overrideWith((ref) async => const <String>{}),
    for (final year in const [LionsYear(2025), LionsYear(2026)])
      yearStatusProvider('c1', year).overrideWith(
        (ref) async =>
            closedYears.contains(year) ? YearStatus(year: year, closedAt: DateTime(2026, 7, 1)) : YearStatus.open(year),
      ),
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

Future<void> _typeName(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(ActivityFormKeys.nameField));
  await tester.enterText(find.byKey(ActivityFormKeys.nameField), 'Campanha do agasalho');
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

Finder _inField(Key field, String text) => find.descendant(of: find.byKey(field), matching: find.text(text));

String? _errorOf(WidgetTester tester, Key field) => tester
    .widget<InputDecorator>(find.ancestor(of: find.byKey(field), matching: find.byType(InputDecorator)).first)
    .decoration
    .errorText;

void main() {
  // REQ-060 C1: the board taps "Nova reunião" on 05/08: 1 form open, start date 05/08 and end date 05/08
  testWidgets('should open a new activity with start and end dates of today', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository, now: DateTime(2026, 8, 5, 21)));

    expect(_inField(ActivityFormKeys.startDateField, '05/08/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.endDateField, S.endDateSameDay), findsOneWidget);
  });

  // REQ-060 C2: the board picks the type and saves: 1 activity on 05/08, back to the screen it came from
  testWidgets('should save the activity of today and go back to the previous screen', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository, now: DateTime(2026, 8, 5, 21)));

    await _typeName(tester);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)));
    expect(find.byType(ActivityFormPage), findsNothing);
    expect(find.byKey(_openFormKey), findsOneWidget);
  });

  // REQ-051: campaign from 20/12 to 22/12 is saved with both dates
  testWidgets('should save start 20/12 and end 22/12 when the campaign spans three days', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)));
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-051: meeting with start and end on 05/08, picking only the start date
  testWidgets('should save 05/08 to 05/08 when only the start date is picked', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 8, 5));

    expect(_inField(ActivityFormKeys.startDateField, '05/08/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.endDateField, S.endDateSameDay), findsOneWidget);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)));
  });

  // REQ-051: start 22/12 and end 20/12 saves no activity
  testWidgets('should not save and show the error on the end date when the end is before the start', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 0);
    expect(_errorOf(tester, ActivityFormKeys.endDateField), S.activityEndBeforeStart);
    expect(_errorOf(tester, ActivityFormKeys.startDateField), isNull);
    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  // REQ-051: an end date already different stays as it was when the start date changes
  testWidgets('should keep the end date when it differed from the start', (tester) async {
    await _openForm(tester, _container(_RangeActivityRepository()));

    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 22));
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 20));

    expect(_inField(ActivityFormKeys.startDateField, '20/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.endDateField, '22/12/2026'), findsOneWidget);
  });

  // REQ-051: the end date error goes away when a date changes, and the fixed range is saved once
  testWidgets('should clear the end date error when a date changes', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);
    expect(_errorOf(tester, ActivityFormKeys.endDateField), S.activityEndBeforeStart);

    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 23));
    expect(_errorOf(tester, ActivityFormKeys.endDateField), isNull);

    await _tap(tester, ActivityFormKeys.saveButton);
    expect(_errorOf(tester, ActivityFormKeys.endDateField), S.activityEndBeforeStart);

    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 24));
    expect(_errorOf(tester, ActivityFormKeys.endDateField), isNull);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 12, 23), endDate: DateTime(2026, 12, 24)));
  });

  // REQ-051: the dates have no time of day, even when now has one
  testWidgets('should send dates without time', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository, now: DateTime(2026, 8, 5, 21, 30)));

    expect(_inField(ActivityFormKeys.startDateField, '05/08/2026'), findsOneWidget);

    await _typeName(tester);
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.lastRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)));
  });

  // REQ-051: the start date decides the year, so a closed year of the start date blocks saving
  testWidgets('should block saving by the year of the start date', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository, closedYears: {const LionsYear(2025)}));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 6, 30));
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 7, 2));

    final message = YearClosed(LionsYear.fromDate(DateTime(2026, 6, 30)).label).message;
    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(message)),
      findsOneWidget,
    );

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 0);
  });

  // REQ-051: editing a three-day activity shows both dates and keeps them
  testWidgets('should seed both dates and keep them when editing', (tester) async {
    final repository = _RangeActivityRepository();
    await _openForm(tester, _container(repository), activityId: 'a1');

    expect(_inField(ActivityFormKeys.startDateField, '20/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.endDateField, '22/12/2026'), findsOneWidget);

    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.createWithDateRangeCalls, 0);
    expect(repository.lastRange, (startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)));
  });

  // REQ-051: a double tap on save writes the activity once
  // REQ-060 C4: double tap on the save button: 1 activity created
  testWidgets('should save once when the save button is tapped twice', (tester) async {
    final repository = _RangeActivityRepository(gated: true);
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.createWithDateRangeCalls, 1);
    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(CircularProgressIndicator)),
      findsOneWidget,
    );

    repository.release();
    await tester.pumpAndSettle();

    expect(repository.createWithDateRangeCalls, 1);
  });

  // REQ-051: without internet the failure goes to the banner and both dates are kept
  testWidgets('should show the banner and keep both dates when the network fails', (tester) async {
    final repository = _RangeActivityRepository(failure: const NetworkFailure());
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(
      find.descendant(
        of: find.byKey(SubmitBarKeys.errorBanner),
        matching: find.text(const NetworkFailure().message),
      ),
      findsOneWidget,
    );
    expect(_inField(ActivityFormKeys.startDateField, '20/12/2026'), findsOneWidget);
    expect(_inField(ActivityFormKeys.endDateField, '22/12/2026'), findsOneWidget);
    expect(_errorOf(tester, ActivityFormKeys.endDateField), isNull);
  });

  // REQ-051: with reduced motion the date text changes without animation
  testWidgets('should not animate the date change when animations are disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityFormPage(),
        ),
      ),
      container: _container(_RangeActivityRepository()),
    );
    await tester.pumpAndSettle();

    for (final field in [ActivityFormKeys.startDateField, ActivityFormKeys.endDateField]) {
      // The field may hold more than one switcher (date text and trailing icon).
      final switchers = tester.widgetList<AnimatedSwitcher>(
        find.descendant(of: find.byKey(field), matching: find.byType(AnimatedSwitcher)),
      );
      expect(switchers, isNotEmpty);
      expect(switchers.map((switcher) => switcher.duration), everyElement(Duration.zero));
    }
  });
}
