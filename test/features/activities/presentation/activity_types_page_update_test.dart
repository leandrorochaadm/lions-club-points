import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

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

const _types = [
  ActivityType(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10),
  ActivityType(id: 't2', clubId: 'c1', name: 'Evento', defaultPoints: 20),
];

class _Spy implements ActivityTypeRepository {
  String? updatedId;
  int updates = 0;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async =>
      const Result.success(_types);

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    updates++;
    updatedId = id;
    return Result.success(ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<void> _edit(WidgetTester tester, _Spy repo, String newName) async {
  final container = ProviderContainer(
    retry: (count, error) => null,
    overrides: [
      currentClubProvider.overrideWith((ref) async => _club),
      allActivityTypesProvider('c1').overrideWith((ref) async => _types),
      activityTypeRepositoryProvider.overrideWithValue(repo),
    ],
  );
  await pumpApp(tester, const ActivityTypesPage(), container: container);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ActivityTypesKeys.rowMenu('t1')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(S.edit));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(ActivityTypesKeys.dialogName), newName);
  await tester.tap(find.byKey(ActivityTypesKeys.dialogSave));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should show duplicate on edit', (tester) async {
    final repo = _Spy();
    await _edit(tester, repo, 'Evento');

    expect(repo.updates, 0);
    expect(find.text(S.activityTypeNameTaken), findsOneWidget);
  });

  testWidgets('should update keeping same name', (tester) async {
    final repo = _Spy();
    await _edit(tester, repo, 'Reunião ordinária');

    expect(repo.updatedId, 't1');
  });
}
