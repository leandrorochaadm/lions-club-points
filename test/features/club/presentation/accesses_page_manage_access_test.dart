import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/manage_access.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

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

const _secretary = ClubAccess(
  id: 'ac1',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'm2',
  memberName: 'Carlos Souza',
  authUserId: 'u2',
);

/// Registra o que a tela pediu ao caso de uso.
class _SpyManageAccess implements ManageAccess {
  final List<Club> issued = [];
  final List<Club> revoked = [];
  ({Club club, ClubRole role})? resetFor;
  ({ClubAccess access, String memberId})? transferred;

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite(Club club) async {
    issued.add(club);
    return const Result.success(PartnerInvite(code: 'LIONS-3F8PQR', role: ClubRole.secretary));
  }

  @override
  Future<Result<void>> revokePartnerInvite(Club club) async {
    revoked.add(club);
    return const Result.success(null);
  }

  @override
  Future<Result<String>> resetAccess(Club club, ClubRole role) async {
    resetFor = (club: club, role: role);
    return const Result.success('69999990002');
  }

  @override
  Future<Result<void>> transfer({required ClubAccess access, required String memberId}) async {
    transferred = (access: access, memberId: memberId);
    return const Result.success(null);
  }
}

void main() {
  ProviderContainer container(_SpyManageAccess spy, {PartnerInvite? invite}) => ProviderContainer(
    overrides: [
      manageAccessProvider.overrideWithValue(spy),
      currentClubProvider.overrideWith((ref) async => _club),
      clubAccessesProvider('c1').overrideWith((ref) async => const [_secretary]),
      clubMembersProvider('c1').overrideWith(
        (ref) async => const [Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa')],
      ),
      partnerInviteProvider.overrideWith((ref) async => invite),
    ],
  );

  testWidgets('issuing the invite goes through ManageAccess with the club', (tester) async {
    final spy = _SpyManageAccess();
    await pumpApp(tester, const AccessesPage(), container: container(spy));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(PartnerInviteKeys.issueButton));
    await tester.pumpAndSettle();

    expect(spy.issued.single.id, 'c1');
  });

  testWidgets('revoking the invite goes through ManageAccess with the club', (tester) async {
    final spy = _SpyManageAccess();
    final invite = PartnerInvite(
      code: 'LIONS-3F8PQR',
      role: ClubRole.secretary,
      expiresAt: DateTime.now().add(const Duration(days: 3)),
    );
    await pumpApp(tester, const AccessesPage(), container: container(spy, invite: invite));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(PartnerInviteKeys.revokeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(spy.revoked.single.id, 'c1');
  });

  testWidgets('resetting the password asks ManageAccess for the role of the club', (tester) async {
    final spy = _SpyManageAccess();
    await pumpApp(tester, const AccessesPage(), container: container(spy));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AccessesKeys.moreMenu(ClubRole.secretary)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AccessesKeys.resetOption(ClubRole.secretary)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(spy.resetFor?.club.id, 'c1');
    expect(spy.resetFor?.role, ClubRole.secretary);
  });

  testWidgets('changing the person transfers the access to the chosen member', (tester) async {
    final spy = _SpyManageAccess();
    await pumpApp(tester, const AccessesPage(), container: container(spy));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AccessesKeys.moreMenu(ClubRole.secretary)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AccessesKeys.changeOption(ClubRole.secretary)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AccessesKeys.memberOption('m1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(spy.transferred?.access, _secretary);
    expect(spy.transferred?.memberId, 'm1');
  });
}
