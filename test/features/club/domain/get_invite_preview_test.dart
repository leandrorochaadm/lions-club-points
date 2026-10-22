import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/usecases/get_invite_preview.dart';
import 'package:mocktail/mocktail.dart';

import 'invite_fakes.dart';

void main() {
  late FakeInviteRepository invites;
  late MockClubRepository legacy;
  final now = DateTime.utc(2027, 3);

  GetInvitePreview build() => GetInvitePreview(legacy, invites: invites, currentUserId: () => 'u1', now: () => now);

  setUp(() {
    invites = FakeInviteRepository();
    legacy = MockClubRepository();
  });

  test('computes the preview in the domain', () async {
    invites.invite = Result.success(
      ClubInvite(code: 'LIONS-AB23CD', kind: InviteKind.founder, createdAt: DateTime.utc(2027)),
    );

    final result = await build()('LIONS-AB23CD');

    expect((result as Success<InvitePreview>).value.status, InviteStatus.valid);
    verifyZeroInteractions(legacy);
  });

  test('missing invite is unknown', () async {
    final result = await build()('LIONS-AB23CD');

    expect((result as Success<InvitePreview>).value.status, InviteStatus.unknown);
  });

  test('repository failure is passed through', () async {
    invites.invite = const Result.failure(networkFailure);

    expect(await build()('LIONS-AB23CD'), isA<Failed<InvitePreview>>());
  });

  test('without the new contract it uses the legacy path', () async {
    when(() => legacy.invitePreview('X')).thenAnswer(
      (_) async => const Result.success(InvitePreview(status: InviteStatus.expired, kind: InviteKind.whenMissing)),
    );

    final result = await GetInvitePreview(legacy)('X');

    expect((result as Success<InvitePreview>).value.status, InviteStatus.expired);
  });
}
