import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 3);

/// Access whose club has no public address.
final _accessWithoutSlug = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  memberName: 'João Silva',
);

/// Only answers once the test completes [pending].
class _PendingMemberAccessRepository extends FakeMemberAccessRepository {
  final pending = Completer<Result<MemberAccess?>>();

  @override
  Future<Result<MemberAccess?>> mine() => pending.future;
}

ProviderContainer _container(FakeMemberAccessRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [nowProvider.overrideWithValue(_now), memberAccessRepositoryProvider.overrideWithValue(repository)],
);

void main() {
  group('member ranking page', () {
    // REQ-088: the ranking tab shows loading while reading the access
    testWidgets('should show loading while reading the access', (tester) async {
      final repository = _PendingMemberAccessRepository();

      await pumpApp(tester, const MemberRankingPage(), container: _container(repository));
      await tester.pump();

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

      repository.pending.complete(const Result<MemberAccess?>.success(null));
      await tester.pumpAndSettle();

      expect(find.byKey(AsyncViewKeys.loading), findsNothing);
    });

    // REQ-088: without access, or without the club address, the tab says the access was not found
    testWidgets('should show no access when the member has no access', (tester) async {
      for (final access in [null, _accessWithoutSlug]) {
        final repository = FakeMemberAccessRepository()..mineResult = Result<MemberAccess?>.success(access);
        await tester.pumpWidget(const SizedBox.shrink());

        await pumpApp(tester, const MemberRankingPage(), container: _container(repository));
        await tester.pumpAndSettle();

        expect(find.byKey(MemberRankingKeys.noAccess), findsOneWidget);
        expect(find.byKey(MemberRankingKeys.page), findsNothing);
        expect(find.text('Acesso não encontrado'), findsOneWidget);
        expect(find.text('Fale com a diretoria do seu clube.'), findsOneWidget);
      }
    });

    // REQ-088: without internet the tab explains the failure and tries again
    testWidgets('should retry after a network failure', (tester) async {
      final repository = FakeMemberAccessRepository()
        ..mineResult = const Result<MemberAccess?>.failure(NetworkFailure());

      await pumpApp(tester, const MemberRankingPage(), container: _container(repository));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(repository.calls, 1);

      await tester.tap(find.text(S.tryAgain));
      await tester.pumpAndSettle();

      expect(repository.calls, 2);
    });
  });
}
