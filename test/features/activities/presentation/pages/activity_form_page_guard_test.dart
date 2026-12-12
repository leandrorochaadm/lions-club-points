import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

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

ProviderContainer _container() {
  const year = LionsYear(2026);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
      currentClubProvider.overrideWith((ref) async => _club),
      offeredActivityTypesProvider('c1').overrideWith(
        (ref) async => const [
          ActivityType(
            id: 't1',
            clubId: 'c1',
            name: 'Reunião ordinária de planejamento das campanhas do ano',
            description: 'Reunião regular do clube.',
            defaultPoints: 10,
          ),
        ],
      ),
      activeMembersProvider('c1').overrideWith(
        (ref) async => const [Member(id: 'm1', clubId: 'c1', firstName: 'Maria', lastName: 'Silva')],
      ),
      globalCausesProvider.overrideWith((ref) async => const [GlobalCause(id: 'g1', name: 'Câncer Infantil')]),
      yearStatusProvider('c1', year).overrideWith((ref) async => YearStatus.open(year)),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(offeredActivityTypesProvider('c1'), (_, _) {});
  container.listen(activeMembersProvider('c1'), (_, _) {});
  container.listen(globalCausesProvider, (_, _) {});
  container.listen(yearStatusProvider('c1', year), (_, _) {});
  return container;
}

void main() {
  testWidgets('activity form screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const ActivityFormPage(), container: _container);
  });
}
