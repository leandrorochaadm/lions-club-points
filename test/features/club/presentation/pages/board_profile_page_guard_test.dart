import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/presentation/pages/board_profile_page.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';

import '../../../../helpers/screen_guard.dart';

// The page only reads the pending count.

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      pendingApprovalsProvider.overrideWith((ref) async => const PendingApprovals()),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(pendingApprovalsProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('board profile screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const BoardProfilePage(), container: _container);
  });
}
