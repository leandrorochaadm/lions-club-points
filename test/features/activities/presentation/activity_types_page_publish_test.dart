import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';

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

final _types = [
  const ActivityType(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10),
  ActivityType(id: 't3', clubId: 'c1', name: 'Visita', defaultPoints: 8, archivedAt: DateTime(2026)),
];

class _Publisher implements PublicSnapshotPublisher {
  final List<(String, LionsYear)> calls = [];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year));
    return const Result<void>.success(null);
  }
}

class _Repo implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async =>
      Result.success(onlyOffered ? _types.where((t) => t.isOffered).toList() : _types);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(ActivityType(id: 'n', clubId: clubId, name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<void>> restore(String id) async => const Result.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  testWidgets('should publish after create, edit and restore', (tester) async {
    final publisher = _Publisher();
    final container = ProviderContainer(
      retry: (count, error) => null,
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        allActivityTypesProvider('c1').overrideWith((ref) async => _types),
        activityTypeRepositoryProvider.overrideWithValue(_Repo()),
        publicSnapshotPublisherProvider.overrideWithValue(publisher),
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
      ],
    );
    await pumpApp(tester, const ActivityTypesPage(), container: container);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivityTypesKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Campanha');
    await tester.enterText(find.byKey(ActivityTypesKeys.dialogPoints), '15');
    await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
    await tester.pumpAndSettle();
    expect(publisher.calls, hasLength(1));

    await tester.tap(find.byKey(ActivityTypesKeys.rowMenu('t1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.edit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), 'Reunião');
    await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
    await tester.pumpAndSettle();
    expect(publisher.calls, hasLength(2));

    await tester.tap(find.byKey(ActivityTypesKeys.toggleArchived));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivityTypesKeys.rowMenu('t3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivityTypesKeys.menuRestore));
    await tester.pumpAndSettle();

    expect(publisher.calls, [
      ('c1', const LionsYear(2026)),
      ('c1', const LionsYear(2026)),
      ('c1', const LionsYear(2026)),
    ]);
  });
}
