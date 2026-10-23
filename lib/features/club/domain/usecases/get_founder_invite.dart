import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Responde "esta conta pode cadastrar clube" no domain.
///
/// Sem [InviteRepository], usa o caminho legado (`ClubRepository.founderInvite`).
class GetFounderInvite {
  const GetFounderInvite(this._legacy, {InviteRepository? invites}) : _invites = invites;

  final ClubRepository _legacy;
  final InviteRepository? _invites;

  Future<Result<FounderInvite>> call() async {
    final invites = _invites;
    if (invites == null) return _legacy.founderInvite();

    switch (await invites.myClaimedInvites()) {
      case Failed(:final failure):
        return Result<FounderInvite>.failure(failure);
      case Success(:final value):
        return Result<FounderInvite>.success(FounderInvite.from(value));
    }
  }
}
