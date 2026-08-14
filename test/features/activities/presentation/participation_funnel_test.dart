import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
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

import '../../../helpers/fake_telemetry.dart';
import '../../../helpers/pump_app.dart';

/// Funnel B — logging a participation, the flow that justifies the product.
///
/// What is under test is the **sequence**: which step is emitted, in what
/// order, and with which properties. That a failed submit shows a banner is the
/// other test file's business.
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

const _types = [
  ActivityType(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10),
  ActivityType(id: 't2', clubId: 'c1', name: 'Evento', defaultPoints: 20),
];

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza'),
];

final _saved = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de setembro',
  date: DateTime(2026, 9, 10),
  points: 10,
);

/// Saves, or fails on demand — enough for the funnel's last step.
///
/// The real [SaveActivity] sits on top of it, because what the form calls is
/// the usecase, and the funnel has to survive its rules.
class _FakeRepository implements ActivityRepository {
  _FakeRepository({this.failure, this.failuresBeforeSuccess = 0});

  final Failure? failure;

  /// How many attempts fail before the next one goes through — the retry the
  /// secretary does without leaving the form.
  int failuresBeforeSuccess;

  Future<Result<Activity>> get _answer async {
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      return const Result.failure(NetworkFailure());
    }
    return failure != null ? Result.failure(failure!) : Result.success(_saved);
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
  }) => _answer;

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => _answer;

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result.success(null);

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => const Result.success({});

  @override
  Future<Result<Activity>> byId(String id) => _answer;

  @override
  Future<Result<void>> cancel(String id) async => const Result.success(null);

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async => const Result.success([]);
}

ProviderContainer _container(
  FakeTelemetry telemetry, {
  Failure? failure,
  int failuresBeforeSuccess = 0,
}) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    telemetryProvider.overrideWith((ref) => telemetry as Telemetry),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => _club),
    offeredActivityTypesProvider('c1').overrideWith((ref) async => _types),
    activeMembersProvider('c1').overrideWith((ref) async => _members),
    globalCausesProvider.overrideWith((ref) async => GlobalCause.sortedByName(const [])),
    yearStatusProvider('c1', const LionsYear(2026)).overrideWith(
      (ref) async => YearStatus.open(const LionsYear(2026)),
    ),
    saveActivityProvider.overrideWithValue(
      SaveActivity(_FakeRepository(failure: failure, failuresBeforeSuccess: failuresBeforeSuccess)),
    ),
  ],
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  if (target.evaluate().length == 1) {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Key key, String text) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(key), text);
  await tester.pumpAndSettle();
}

void main() {
  late FakeTelemetry telemetry;

  setUp(() => telemetry = FakeTelemetry());

  testWidgets('opening the form is the first step of the funnel', (tester) async {
    await pumpApp(tester, const ActivityFormPage(), container: _container(telemetry));
    await tester.pumpAndSettle();

    expect(telemetry.countOf(AppEvent.participationStarted), 1);
  });

  testWidgets('picking a type is the second step', (tester) async {
    await pumpApp(tester, const ActivityFormPage(), container: _container(telemetry));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(ActivityFormKeys.typeField));
    await _tap(tester, find.text('Evento').last);

    expect(telemetry.countOf(AppEvent.participationTypeSelected), 1);
  });

  testWidgets('marking attendance carries how many — never who', (tester) async {
    await pumpApp(tester, const ActivityFormPage(), container: _container(telemetry));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Ana Costa'));
    await _tap(tester, find.text('Carlos Souza'));

    final marked = telemetry.of(AppEvent.participationAttendanceMarked);
    expect(marked.map((e) => e.props[EventProps.count]), [1, 2]);
    // The member's name is data of a third party who never consented — the
    // member is not even a user of this system.
    for (final event in telemetry.events) {
      expect(event.props.values.join(), isNot(contains('Ana')));
      expect(event.props.values.join(), isNot(contains('Costa')));
    }
  });

  testWidgets('saving closes the funnel with duration, count and editing', (tester) async {
    await pumpApp(tester, const ActivityFormPage(), container: _container(telemetry));
    await tester.pumpAndSettle();

    await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');
    await _tap(tester, find.text('Ana Costa'));
    await _tap(tester, find.byKey(SubmitBarKeys.submit));

    final saved = telemetry.of(AppEvent.participationSaved).single;
    // The number that compares against the "before": adding up paper minutes by
    // hand at the end of the year.
    expect(saved.props[EventProps.durationMs], isA<int>());
    expect(saved.props[EventProps.attendeeCount], 1);
    expect(saved.props[EventProps.editing], isFalse);
  });

  testWidgets('a failed submit closes the step as failed, with the reason', (tester) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(telemetry, failure: const YearClosed('2026-2027')),
    );
    await tester.pumpAndSettle();

    await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');
    await _tap(tester, find.byKey(SubmitBarKeys.submit));

    expect(telemetry.countOf(AppEvent.participationSaved), 0);
    expect(
      telemetry.of(AppEvent.participationFailed).single.props[EventProps.reason],
      'expected:year_closed',
    );
    // The funnel step and the shown failure are different questions, and both
    // are answered: "how many gave up here" and "did the user see an error".
    expect(telemetry.countOf(AppEvent.errorShown), 1);
  });

  testWidgets('a retry that works after a failure still carries duration_ms', (tester) async {
    await pumpApp(
      tester,
      const ActivityFormPage(),
      container: _container(telemetry, failuresBeforeSuccess: 1),
    );
    await tester.pumpAndSettle();
    await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');

    await _tap(tester, find.byKey(SubmitBarKeys.submit));
    await _tap(tester, find.byKey(SubmitBarKeys.submit));

    // The stopwatch is not reset by an attempt that failed: what is measured is
    // the time to complete the task, and the failed attempt is part of it.
    expect(telemetry.countOf(AppEvent.participationFailed), 1);
    final saved = telemetry.of(AppEvent.participationSaved).single;
    expect(saved.props[EventProps.durationMs], isA<int>());
  });

  testWidgets('the whole sequence comes out in order', (tester) async {
    await pumpApp(tester, const ActivityFormPage(), container: _container(telemetry));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(ActivityFormKeys.typeField));
    await _tap(tester, find.text('Evento').last);
    await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');
    await _tap(tester, find.text('Ana Costa'));
    await _tap(tester, find.byKey(SubmitBarKeys.submit));

    expect(telemetry.events.map((e) => e.event), [
      AppEvent.participationStarted,
      AppEvent.participationTypeSelected,
      AppEvent.participationAttendanceMarked,
      AppEvent.participationSaved,
    ]);
  });
}
