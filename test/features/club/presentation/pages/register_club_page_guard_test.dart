import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../../helpers/screen_guard.dart';

// A pending invite opens the whole form.

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      founderInviteProvider.overrideWith((ref) async => const FounderInvite(pending: true)),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(founderInviteProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('register club screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const RegisterClubPage(), container: _container);
  });
}
