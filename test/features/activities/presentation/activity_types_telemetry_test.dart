import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/restore_activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../helpers/fake_telemetry.dart';
import '../../../helpers/pump_app.dart';

/// The catalog events, and the one rule that matters about them: **an operation
/// that failed did not change the catalog**, so it is not a step.
///
/// It is a separate file from `activity_types_page_test.dart` on purpose: what
/// is under test here is the emission, not the screen.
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

final _archived = ActivityType(
  id: 't3',
  clubId: 'c1',
  name: 'Visita a outro clube',
  defaultPoints: 8,
  archivedAt: DateTime(2026),
);

class _SpyRepository implements ActivityTypeRepository {
  _SpyRepository({required this.types, this.restoreFailure});

  final List<ActivityType> types;
  final Failure? restoreFailure;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async =>
      Result.success(onlyOffered ? types.where((type) => type.isOffered).toList() : types);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(
    ActivityType(id: 'novo', clubId: clubId, name: name, defaultPoints: defaultPoints),
  );

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<void>> archive(String id) async => const Result.success(null);

  @override
  Future<Result<void>> restore(String id) async =>
      restoreFailure != null ? Result.failure(restoreFailure!) : const Result.success(null);
}

/// REQ-082: the flag writer the page needs; these tests never touch the switch.
class _NoopStreakWriter implements ActivityTypeStreakWriter {
  const _NoopStreakWriter();

  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) async =>
      const Result<void>.success(null);
}

Future<void> _pump(
  WidgetTester tester,
  FakeTelemetry telemetry, {
  required List<ActivityType> types,
  Failure? restoreFailure,
}) async {
  final repository = _SpyRepository(types: types, restoreFailure: restoreFailure);
  await pumpApp(
    tester,
    const ActivityTypesPage(),
    container: ProviderContainer(
      retry: (count, error) => null,
      overrides: [
        telemetryProvider.overrideWith((ref) => telemetry as Telemetry),
        currentClubProvider.overrideWith((ref) async => _club),
        allActivityTypesProvider('c1').overrideWith((ref) async => types),
        activityTypeRepositoryProvider.overrideWithValue(repository),
        createActivityTypeProvider.overrideWithValue(CreateActivityType(repository)),
        restoreActivityTypeProvider.overrideWithValue(RestoreActivityType(repository)),
        // REQ-082: the page also writes Conta na sequência; no screen test reaches the database.
        activityTypeStreakWriterProvider.overrideWithValue(const _NoopStreakWriter()),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _restore(WidgetTester tester) async {
  await tester.tap(find.byKey(ActivityTypesKeys.toggleArchived));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ActivityTypesKeys.rowMenu(_archived.id)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ActivityTypesKeys.menuRestore));
  await tester.pumpAndSettle();
}

void main() {
  late FakeTelemetry telemetry;

  setUp(() => telemetry = FakeTelemetry());

  testWidgets('reactivating a type is a step', (tester) async {
    await _pump(tester, telemetry, types: [_archived]);

    await _restore(tester);

    expect(telemetry.countOf(AppEvent.activityTypeRestored), 1);
  });

  testWidgets('a reactivation refused by the repository is not a step', (tester) async {
    await _pump(tester, telemetry, types: [_archived], restoreFailure: const PermissionDenied());

    await _restore(tester);

    // The catalog did not change, and counting it would corrupt exactly the
    // number this event exists to measure.
    expect(telemetry.countOf(AppEvent.activityTypeRestored), 0);
  });
}
