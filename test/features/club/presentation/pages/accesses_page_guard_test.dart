import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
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

const _accesses = [
  ClubAccess(
    id: 'ac1',
    clubId: 'c1',
    role: ClubRole.president,
    memberId: 'm1',
    memberName: 'Maria Silva',
    authUserId: 'u1',
    identity: '69999990001',
  ),
  ClubAccess(
    id: 'ac2',
    clubId: 'c1',
    role: ClubRole.secretary,
    memberId: 'm2',
    memberName: 'Carlos Souza',
    authUserId: 'u2',
    identity: '69999990002',
  ),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      currentClubProvider.overrideWith((ref) async => _club),
      clubAccessesProvider('c1').overrideWith((ref) async => _accesses),
      clubMembersProvider('c1').overrideWith((ref) async => const []),
      partnerInviteProvider.overrideWith((ref) async => null),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(clubAccessesProvider('c1'), (_, _) {});
  container.listen(clubMembersProvider('c1'), (_, _) {});
  container.listen(partnerInviteProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('accesses screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const AccessesPage(), container: _container);
  });
}
