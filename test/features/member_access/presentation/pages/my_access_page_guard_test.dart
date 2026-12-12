import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/my_access_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/screen_guard.dart';

final _now = DateTime(2026, 12, 3);
const _slug = 'modelo-7k2m';

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: _slug,
  memberName: 'João Silva',
);

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    nowProvider.overrideWithValue(_now),
    memberAccessRepositoryProvider.overrideWithValue(
      FakeMemberAccessRepository()..mineResult = Result.success(_access),
    ),
  ],
);

void main() {
  testWidgets('my access screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MyAccessPage(),
      container: _container,
    );
  });
}
