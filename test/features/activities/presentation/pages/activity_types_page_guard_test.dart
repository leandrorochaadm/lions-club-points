import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../../helpers/screen_guard.dart';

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

/// A long enough list to scroll with 200% text, with the archived filter and the streak mark.
final _types = [
  for (var index = 1; index <= 12; index++)
    ActivityType(
      id: 't$index',
      clubId: 'c1',
      name: 'Visita a outro clube do distrito $index',
      description: 'Reunião regular do clube, na sede ou em outro lugar combinado.',
      defaultPoints: 100,
      countsForStreak: index.isOdd,
      archivedAt: index == 12 ? DateTime(2026) : null,
    ),
];

/// The screen only builds the repository here: nothing is written.
class _FakeRepository implements ActivityTypeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The switch of the details sheet is never touched here.
class _NoopStreakWriter implements ActivityTypeStreakWriter {
  const _NoopStreakWriter();

  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) async =>
      const Result<void>.success(null);
}

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      currentClubProvider.overrideWith((ref) async => _club),
      allActivityTypesProvider('c1').overrideWith((ref) async => _types),
      activityTypeRepositoryProvider.overrideWithValue(_FakeRepository()),
      activityTypeStreakWriterProvider.overrideWithValue(const _NoopStreakWriter()),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(allActivityTypesProvider('c1'), (_, _) {});
  return container;
}

void main() {
  testWidgets('activity types screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const ActivityTypesPage(), container: _container);
  });
}
