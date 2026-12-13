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
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ValueSwitcher;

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

/// Tall enough to lay out the whole form without scrolling.
const _tallScreen = Size(360, 2400);

const _fieldKeys = [
  ActivityFormKeys.typeField,
  ActivityFormKeys.nameField,
  ActivityFormKeys.pointsField,
  ActivityFormKeys.causeField,
  ActivityFormKeys.noteField,
  ActivityFormKeys.startDateField,
  ActivityFormKeys.endDateField,
];

typedef _CreateCall = ({String name, String activityTypeId, DateTime startDate, DateTime endDate, int points});

/// Records the activity creations; every method not used here throws.
class _FieldsActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  int createWithDateRangeCalls = 0;
  _CreateCall? lastCreate;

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
    lastCreate = (name: name, activityTypeId: activityTypeId, startDate: startDate, endDate: endDate, points: points);
    return Result<Activity>.success(
      Activity(
        id: 'a1',
        clubId: clubId,
        activityTypeId: activityTypeId,
        typeName: 'Campanha',
        name: name,
        startDate: startDate,
        endDate: endDate,
        points: points,
      ),
    );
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

ProviderContainer _container(_FieldsActivityRepository repository) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => _club),
    offeredActivityTypesProvider('c1').overrideWith((ref) async => _types),
    activeMembersProvider('c1').overrideWith((ref) async => _members),
    globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
    for (final year in const [LionsYear(2025), LionsYear(2026)])
      yearStatusProvider('c1', year).overrideWith((ref) async => YearStatus.open(year)),
    activityRepositoryProvider.overrideWithValue(repository),
    saveActivityProvider.overrideWithValue(SaveActivity(repository)),
  ],
);

/// Opens the form on top of a host screen, so that leaving it after saving is observable.
Future<void> _openForm(WidgetTester tester, ProviderContainer container, {Size size = const Size(360, 780)}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            key: _openFormKey,
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => const ActivityFormPage())),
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

void main() {
  // REQ-055: "Campanha do agasalho", type "Campanha" worth 10 points, from 20 to 22/12: 1 activity saved with 10
  // points and no time of day
  testWidgets('should save 1 activity with 10 points and no time when the campaign is from 20/12 to 22/12', (
    tester,
  ) async {
    final repository = _FieldsActivityRepository();
    await _openForm(tester, _container(repository));

    await _typeName(tester);
    await _pickDate(tester, ActivityFormKeys.startDateField, DateTime(2026, 12, 20));
    await _pickDate(tester, ActivityFormKeys.endDateField, DateTime(2026, 12, 22));
    await _tap(tester, ActivityFormKeys.saveButton);

    expect(repository.createWithDateRangeCalls, 1);
    expect(repository.lastCreate, (
      name: 'Campanha do agasalho',
      activityTypeId: 't1',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      points: 10,
    ));
    expect(find.byType(ActivityFormPage), findsNothing);
  });

  // REQ-055: the fields are activity type, name, points, global cause, "O que aconteceu?", start date and end date,
  // followed by the participants
  testWidgets('should show the fields in the REQ-055 order', (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);

    final keys = [..._fieldKeys, ActivityFormKeys.participantsList];
    final tops = [for (final key in keys) tester.getTopLeft(find.byKey(key)).dy];

    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1]), reason: '${keys[i]} should be below ${keys[i - 1]}');
    }
  });

  // REQ-055: the form asks for activity type, points, global cause, "O que aconteceu?", start date and end date
  testWidgets("should label the type field 'Tipo de evento'", (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);

    expect(S.activityType, 'Tipo de evento');
    for (final label in [
      S.activityType,
      S.activityPoints,
      '${S.globalCause} ${S.optionalField}',
      '${S.activityNote} ${S.optionalField}',
      S.startDate,
      S.endDate,
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  // REQ-055: the activity has no time of day, so the form does not ask for one
  testWidgets('should not ask for a time', (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);

    expect(find.byIcon(Icons.access_time), findsNothing);
    expect(find.byIcon(Icons.schedule), findsNothing);

    for (final field in [ActivityFormKeys.startDateField, ActivityFormKeys.endDateField]) {
      expect(find.descendant(of: find.byKey(field), matching: find.textContaining(RegExp(r'\d:\d'))), findsNothing);

      await _tap(tester, field);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.byType(TimePickerDialog), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.byType(TimePickerDialog), findsNothing);
    }
  });

  // REQ-055: the points come from the activity type "Campanha" (10 points) and cannot be typed
  testWidgets('should show the type points read-only', (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);

    final points = find.byKey(ActivityFormKeys.pointsField);
    expect(find.descendant(of: points, matching: find.text('10')), findsOneWidget);
    expect(find.descendant(of: points, matching: find.byType(EditableText)), findsNothing);
    expect(S.activityPointsFromType, 'Definido pelo tipo de evento.');
    expect(find.descendant(of: points, matching: find.text(S.activityPointsFromType)), findsOneWidget);
  });

  // REQ-058: the new activity form adds the poll choice to the cascade, and every block ends fully shown
  testWidgets('should finish the staggered entrance with every field shown', (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);

    expect(find.byType(StaggeredEntrance), findsNWidgets(_fieldKeys.length + 1));
    for (final key in [..._fieldKeys, ActivityFormKeys.pollSwitch]) {
      expect(find.ancestor(of: find.byKey(key), matching: find.byType(StaggeredEntrance)), findsOneWidget);
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: find.byKey(key), matching: find.byType(FadeTransition)),
      );
      expect(fades.every((fade) => fade.opacity.value == 1), isTrue, reason: '$key should be fully opaque');
    }
  });

  testWidgets('should switch the points with ValueSwitcher', (tester) async {
    await _openForm(tester, _container(_FieldsActivityRepository()), size: _tallScreen);
    await tester.pumpAndSettle();

    final points = find.byKey(ActivityFormKeys.pointsField);
    expect(find.ancestor(of: points, matching: find.byType(ValueSwitcher)), findsOneWidget);
    expect(find.descendant(of: points, matching: find.text('10')), findsOneWidget);
  });
}
