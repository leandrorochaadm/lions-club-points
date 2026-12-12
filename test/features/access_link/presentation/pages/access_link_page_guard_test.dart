import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/access_link_history_fakes.dart';
import '../../../../helpers/screen_guard.dart';

const _club = Club(
  id: 'club-modelo',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LA-4',
  cnpj: '00000000000000',
  address: 'Rua Um, 1',
  presidentName: 'Maria Souza',
  presidentWhatsApp: '69999990002',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990003',
  slug: 'modelo-7k2m',
);

const _joao = Member(id: 'm-joao', clubId: 'club-modelo', firstName: 'João', lastName: 'Silva', active: true);

/// A long enough history to scroll with 200% text.
final _history = [
  for (var day = 1; day <= 6; day++)
    AccessLinkHistoryEntry(
      link: AccessLink(
        id: 'l$day',
        clubId: 'club-modelo',
        memberId: 'm-joao',
        createdAt: DateTime(2026, 11, day, 8),
        usedAt: DateTime(2026, 11, day, 9),
        usedWhatsApp: '69977770009',
      ),
      holdsAccess: day == 6,
    ),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      currentClubProvider.overrideWith((ref) async => _club),
      clubMembersProvider('club-modelo').overrideWith((ref) async => const [_joao]),
      accessLinkHistoryRepositoryProvider.overrideWithValue(
        FakeAccessLinkHistoryRepository()..historyResult = Result.success(_history),
      ),
      nowProvider.overrideWithValue(DateTime.utc(2026, 12, 4, 15)),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(currentClubProvider, (_, _) {});
  container.listen(clubMembersProvider('club-modelo'), (_, _) {});
  container.listen(accessLinkHistoryProvider('m-joao'), (_, _) {});
  return container;
}

void main() {
  testWidgets('access link screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const AccessLinkPage(memberId: 'm-joao'),
      container: _container,
    );
  });
}
