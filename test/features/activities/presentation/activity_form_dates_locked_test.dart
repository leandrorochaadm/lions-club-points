import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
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
import 'package:tekton_core/tekton_core.dart' show AppIcons, PressScale;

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

const _types = [ActivityType(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10)];

const _members = [Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa')];

const _lockedMessage = 'Este evento já tem presenças. Para mudar a data, cancele e cadastre de novo.';

const _openFormKey = Key('test-open-form');

const _dateFields = [ActivityFormKeys.startDateField, ActivityFormKeys.endDateField];

Activity _meeting({required int attendanceCount}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de agosto',
  startDate: DateTime(2026, 8, 5),
  endDate: DateTime(2026, 8, 5),
  points: 10,
  attendanceCount: attendanceCount,
);

/// Finds no other activity and records the writes.
class _RecordingRepository implements ActivityRepository, ActivityDateRangeWriter {
  int createWithDateRangeCalls = 0;
  int updateWithDateRangeCalls = 0;
  String? savedName;
  ({DateTime startDate, DateTime endDate})? lastRange;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async =>
      const Result<List<Activity>>.success([]);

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
    return Result.success(_meeting(attendanceCount: 0));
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
    savedName = name;
    lastRange = (startDate: startDate, endDate: endDate);
    return Result.success(_meeting(attendanceCount: 0));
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

/// Keeps the drafts the form sends, then runs the real use case.
class _RecordingSaveActivity extends SaveActivity {
  _RecordingSaveActivity(super.repository);

  final List<ActivityDraft> drafts = [];

  @override
  Future<Result<String>> call(ActivityDraft draft) {
    drafts.add(draft);
    return super.call(draft);
  }
}

ProviderContainer _container(_RecordingRepository repository, {Activity? edited, SaveActivity? save}) =>
    ProviderContainer(
      retry: (count, error) => null,
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 8, 5)),
        currentClubProvider.overrideWith((ref) async => _club),
        offeredActivityTypesProvider('c1').overrideWith((ref) async => _types),
        activeMembersProvider('c1').overrideWith((ref) async => _members),
        globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
        if (edited != null) ...[
          activityByIdProvider(edited.id).overrideWith((ref) async => edited),
          activityAttendanceProvider(edited.id).overrideWith((ref) async => const <String>{'m1'}),
        ],
        for (final year in const [LionsYear(2025), LionsYear(2026)])
          yearStatusProvider('c1', year).overrideWith((ref) async => YearStatus.open(year)),
        activityRepositoryProvider.overrideWithValue(repository),
        saveActivityProvider.overrideWithValue(save ?? SaveActivity(repository)),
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

/// Picks [date] through the typing mode of the date picker opened by [field].
Future<void> _pickDate(WidgetTester tester, Key field, DateTime date) async {
  await _tap(tester, field);
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, Fmt.date(date));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

InputDecoration _decorationOf(WidgetTester tester, Key field) => tester
    .widget<InputDecorator>(find.ancestor(of: find.byKey(field), matching: find.byType(InputDecorator)).first)
    .decoration;

Finder _iconIn(Key field, IconData icon) => find.descendant(of: find.byKey(field), matching: find.byIcon(icon));

void main() {
  // REQ-075: editing the meeting of 08/05 with 20 attendances: 0 date changes, activity with attendance warning
  testWidgets('should disable both date fields and show the notice when activity has attendance', (tester) async {
    final repository = _RecordingRepository();
    await _openForm(tester, _container(repository, edited: _meeting(attendanceCount: 20)), activityId: 'a1');

    expect(find.byKey(ActivityFormKeys.datesLockedNotice), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(ActivityFormKeys.datesLockedNotice), matching: find.text(_lockedMessage)),
      findsOneWidget,
    );
    expect(S.activityDatesLocked, _lockedMessage);

    for (final field in _dateFields) {
      expect(_decorationOf(tester, field).enabled, isFalse);
      expect(tester.widget<PressScale>(find.byKey(field)).onTap, isNull);
      expect(_iconIn(field, AppIcons.lock.regular), findsOneWidget);
      expect(_iconIn(field, AppIcons.calendar.regular), findsNothing);

      await tester.ensureVisible(find.byKey(field));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(field), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsNothing);
    }

    expect(
      tester.getTopLeft(find.byKey(ActivityFormKeys.datesLockedNotice)).dy,
      greaterThan(tester.getBottomLeft(find.byKey(ActivityFormKeys.endDateField)).dy),
    );
  });

  // REQ-075: with 20 attendances, changing only the name is saved with the same dates
  testWidgets('should save name change of activity with attendance', (tester) async {
    final repository = _RecordingRepository();
    final save = _RecordingSaveActivity(repository);
    final meeting = _meeting(attendanceCount: 20);
    await _openForm(
      tester,
      _container(repository, edited: meeting, save: save),
      activityId: 'a1',
    );

    await tester.ensureVisible(find.byKey(ActivityFormKeys.nameField));
    await tester.enterText(find.byKey(ActivityFormKeys.nameField), 'Reunião festiva');
    await tester.pumpAndSettle();
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(save.drafts, hasLength(1));
    expect(save.drafts.single.original, meeting);
    expect(save.drafts.single.startDate, DateTime(2026, 8, 5));
    expect(save.drafts.single.endDate, DateTime(2026, 8, 5));
    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.savedName, 'Reunião festiva');
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-075: meeting of 08/05 with 0 attendances, changing to 08/06: 1 activity saved on 08/06
  testWidgets('should save new date when activity has no attendance', (tester) async {
    final repository = _RecordingRepository();
    await _openForm(tester, _container(repository, edited: _meeting(attendanceCount: 0)), activityId: 'a1');

    expect(find.byKey(ActivityFormKeys.datesLockedNotice), findsNothing);

    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 8, 6));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.lastRange, (startDate: DateTime(2026, 8, 6), endDate: DateTime(2026, 8, 6)));
    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-075: a new activity has no attendance, so both date fields are enabled and there is no warning
  testWidgets('should not show the notice on a new activity', (tester) async {
    await _openForm(tester, _container(_RecordingRepository()));

    expect(find.byKey(ActivityFormKeys.datesLockedNotice), findsNothing);
    expect(find.text(_lockedMessage), findsNothing);
    for (final field in _dateFields) {
      expect(_decorationOf(tester, field).enabled, isTrue);
      expect(tester.widget<PressScale>(find.byKey(field)).onTap, isNotNull);
      expect(_iconIn(field, AppIcons.calendar.regular), findsOneWidget);
      expect(_iconIn(field, AppIcons.lock.regular), findsNothing);
    }
  });

  // REQ-075: with reduced motion the locked fields and the warning appear without animation
  testWidgets('should not animate the locked dates when animations are disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityFormPage(activityId: 'a1'),
        ),
      ),
      container: _container(_RecordingRepository(), edited: _meeting(attendanceCount: 20)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivityFormKeys.datesLockedNotice), findsOneWidget);
    for (final field in _dateFields) {
      final switchers = tester.widgetList<AnimatedSwitcher>(
        find.descendant(of: find.byKey(field), matching: find.byType(AnimatedSwitcher)),
      );
      // One for the date text and one for the calendar to lock icon.
      expect(switchers, hasLength(2));
      expect(switchers.map((switcher) => switcher.duration), everyElement(Duration.zero));
    }
  });
}
