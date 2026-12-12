import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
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

/// A long enough list to scroll with 200% text.
final _activities = [
  for (var index = 1; index <= 12; index++)
    Activity(
      id: 'a$index',
      clubId: 'c1',
      activityTypeId: 't1',
      typeName: 'Reunião ordinária',
      name: 'Reunião ordinária de número $index',
      note: 'Arrecadamos 120 kg de alimentos para as famílias do bairro',
      startDate: DateTime(2026, 8, index),
      points: 10,
      attendanceCount: index,
    ),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
      currentClubProvider.overrideWith((ref) async => _club),
      clubActivitiesProvider('c1', const LionsYear(2026)).overrideWith((ref) async => _activities),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(clubActivitiesProvider('c1', const LionsYear(2026)), (_, _) {});
  return container;
}

void main() {
  testWidgets('activities screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const ActivitiesPage(), container: _container);
  });
}
