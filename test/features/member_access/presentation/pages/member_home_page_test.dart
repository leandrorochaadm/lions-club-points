import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_home_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_ambient.dart';
import '../../../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: 'ji-parana',
  memberName: 'João Silva',
);

final _statement = Statement(
  memberId: 'm1',
  memberName: 'João Silva',
  year: _year,
  entries: [StatementEntry(date: DateTime(2026, 8, 5), label: 'Reunião', points: 120)],
);

ProviderContainer _container(FakeMemberAccessRepository repository, {Statement? statement}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberAccessRepositoryProvider.overrideWithValue(repository),
    publicMemberStatementProvider('ji-parana', _year, 'm1').overrideWith((ref) async => statement ?? _statement),
    nowProvider.overrideWithValue(_now),
  ],
);

FakeMemberAccessRepository _repositoryWithAccess() =>
    FakeMemberAccessRepository()..mineResult = Result.success(_access);

/// Answers only when the test completes [pending].
class _PendingMemberAccessRepository extends FakeMemberAccessRepository {
  final pending = Completer<Result<MemberAccess?>>();

  @override
  Future<Result<MemberAccess?>> mine() => pending.future;
}

Future<void> _pumpPage(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(tester, const MemberHomePage(), container: container);
  await pumpAmbient(tester);
}

void main() {
  // REQ-001: João, an approved member, signs in and sees the 120 points on the statement
  testWidgets('should show the member statement with 120 points', (tester) async {
    await _pumpPage(tester, _container(_repositoryWithAccess()));

    expect(find.byKey(MemberHomeKeys.page), findsOneWidget);
    expect(find.text('Lions Clube de Ji-Paraná'), findsOneWidget);
    expect(find.text('João Silva'), findsOneWidget);
    expect(find.descendant(of: find.byKey(RankingKeys.statementTotal), matching: find.text('120')), findsOneWidget);
  });

  // REQ-001: an account flagged as member without an access row sees that the access was not found
  testWidgets('should show no access when the member has no access', (tester) async {
    await _pumpPage(tester, _container(FakeMemberAccessRepository()));

    expect(find.byKey(MemberHomeKeys.noAccess), findsOneWidget);
    expect(find.text('Acesso não encontrado'), findsOneWidget);
    expect(find.text('Fale com a diretoria do seu clube.'), findsOneWidget);
    expect(find.byKey(RankingKeys.statementTotal), findsNothing);
  });

  // REQ-001: a member with nothing recorded in the year sees the empty statement
  testWidgets('should show the empty statement', (tester) async {
    await _pumpPage(tester, _container(_repositoryWithAccess(), statement: _statement.copyWith(entries: [])));

    expect(find.text(S.statementEmptyTitle), findsOneWidget);
  });

  // REQ-001: a loading indicator is shown while the access is being read
  testWidgets('should show loading while reading the access', (tester) async {
    final repository = _PendingMemberAccessRepository();

    await pumpApp(tester, const MemberHomePage(), container: _container(repository));
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

    repository.pending.complete(Result.success(_access));
    await pumpAmbient(tester);
  });

  // REQ-001: without internet the member sees the failure message and can try again
  testWidgets('should retry after a network failure', (tester) async {
    final repository = FakeMemberAccessRepository()..mineResult = const Result.failure(NetworkFailure());
    await _pumpPage(tester, _container(repository));

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(repository.calls, 1);

    await tester.tap(find.text(S.tryAgain));
    await pumpAmbient(tester);

    expect(repository.calls, 2);
  });

  // REQ-001: the member home offers the sign out button and no back arrow
  testWidgets('should show the sign out button', (tester) async {
    await _pumpPage(tester, _container(_repositoryWithAccess()));

    expect(find.byKey(SignOutKeys.button), findsOneWidget);
    expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
  });
}
