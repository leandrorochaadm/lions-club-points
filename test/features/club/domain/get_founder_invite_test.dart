import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/usecases/get_founder_invite.dart';
import 'package:mocktail/mocktail.dart';

import 'invite_fakes.dart';

void main() {
  late FakeInviteRepository invites;
  late MockClubRepository legacy;

  setUp(() {
    invites = FakeInviteRepository();
    legacy = MockClubRepository();
  });

  test('pending when the user holds an unused founder invite', () async {
    invites.claimedInvites = Result.success([
      ClubInvite(code: 'LIONS-AB23CD', kind: InviteKind.founder, createdAt: DateTime.utc(2027)),
    ]);

    final result = await GetFounderInvite(legacy, invites: invites)();

    expect((result as Success<FounderInvite>).value.pending, isTrue);
  });

  test('failure is passed through', () async {
    invites.claimedInvites = const Result.failure(networkFailure);

    expect(await GetFounderInvite(legacy, invites: invites)(), isA<Failed<FounderInvite>>());
  });

  test('without the new contract it uses the legacy path', () async {
    when(() => legacy.founderInvite()).thenAnswer((_) async => const Result.success(FounderInvite.none));

    await GetFounderInvite(legacy)();

    verify(() => legacy.founderInvite()).called(1);
  });
}
