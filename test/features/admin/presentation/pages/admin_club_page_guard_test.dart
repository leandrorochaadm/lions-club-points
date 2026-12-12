import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_club_page.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';

import '../../../../helpers/screen_guard.dart';
import '../../admin_fakes.dart';

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      adminRepositoryProvider.overrideWithValue(FakeAdminRepository(detail: detalhePadrao())),
      nowProvider.overrideWithValue(DateTime(2026, 12, 11)),
    ],
  );
  container.listen(adminClubDetailProvider('c1'), (_, _) {});
  return container;
}

void main() {
  testWidgets(
    'AdminClubPage has no overflow and respects reduce motion',
    (tester) => expectScreenGuards(
      tester,
      build: () => const AdminClubPage(clubId: 'c1'),
      container: _container,
    ),
  );
}
