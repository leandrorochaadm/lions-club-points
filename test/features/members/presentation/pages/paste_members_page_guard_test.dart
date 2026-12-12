import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/member_repository_fakes.dart';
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

/// A long enough list to scroll with 200% text, with one member out of the dispute.
final _members = [
  for (var index = 1; index <= 12; index++)
    Member(id: 'm$index', clubId: 'c1', firstName: 'Ana Carolina', lastName: 'de Albuquerque $index'),
  const Member(id: 'm13', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza', active: false),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      currentClubProvider.overrideWith((ref) async => _club),
      memberRepositoryProvider.overrideWithValue(SpyMemberRepository(members: _members)),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(clubMembersProvider('c1'), (_, _) {});
  return container;
}

void main() {
  testWidgets('paste members screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const PasteMembersPage(), container: _container);
  });
}
