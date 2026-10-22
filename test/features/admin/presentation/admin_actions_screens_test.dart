import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/usecases/admin_actions.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_club_page.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_page.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

import '../../../helpers/pump_app.dart';
import '../admin_fakes.dart';

/// Registra o que as telas pedem ao caso de uso.
class _SpyAdminActions implements AdminActions {
  final List<String> log = [];
  Club? club;

  @override
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role}) async {
    log.add('revoke $clubId ${role.apiValue}');
    return const Result<void>.success(null);
  }

  @override
  Future<Result<AdminInvite>> issueFounderInvite({required String note}) async {
    log.add('founder $note');
    return Result<AdminInvite>.success(AdminInvite(code: 'LIONS-SPY001', note: note));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container(FakeAdminRepository repo, _SpyAdminActions spy) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [adminRepositoryProvider.overrideWithValue(repo), adminActionsProvider.overrideWithValue(spy)],
);

void main() {
  setUpAll(() => initializeDateFormatting(Fmt.locale));

  testWidgets('revogar acesso passa pelo caso de uso, não pelo repositório', (tester) async {
    final repo = FakeAdminRepository(detail: detalhePadrao());
    final spy = _SpyAdminActions();
    await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo, spy));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.accessMenu(ClubRole.president.value)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AdminKeys.revokeAccessOption(ClubRole.president.value)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(spy.log, ['revoke c1 president']);
    expect(repo.revokedAccess, isNull);
  });

  testWidgets('emitir convite de fundação passa pelo caso de uso', (tester) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    final spy = _SpyAdminActions();
    await pumpApp(tester, const AdminPage(), container: _container(repo, spy));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.issueInviteButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AdminKeys.inviteNoteField), 'Lions Y');
    await tester.tap(find.byKey(AdminKeys.inviteConfirmButton));
    await tester.pumpAndSettle();

    expect(spy.log, ['founder Lions Y']);
    expect(repo.issuedNote, isNull);
  });
}
