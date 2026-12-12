import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_profile_page.dart';

import '../../../../helpers/screen_guard.dart';

/// Nothing of the session is used to draw the page.
class _FakeAuth implements AuthRepository {
  @override
  Future<Result<void>> signOut() async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())],
);

void main() {
  testWidgets('member profile screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MemberProfilePage(),
      container: _container,
    );
  });
}
