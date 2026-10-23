import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Compõe a leitura do convite e a prévia calculada no domain.
///
/// Sem [InviteRepository], usa o caminho legado (`ClubRepository.invitePreview`).
class GetInvitePreview {
  const GetInvitePreview(
    this._legacy, {
    InviteRepository? invites,
    String? Function()? currentUserId,
    DateTime Function()? now,
  }) : _invites = invites,
       _currentUserId = currentUserId,
       _now = now,
       assert(invites == null || (currentUserId != null && now != null));

  final ClubRepository _legacy;
  final InviteRepository? _invites;
  final String? Function()? _currentUserId;
  final DateTime Function()? _now;

  Future<Result<InvitePreview>> call(String code) async {
    final invites = _invites;
    if (invites == null) return _legacy.invitePreview(code);

    switch (await invites.inviteByCode(code)) {
      case Failed(:final failure):
        return Result<InvitePreview>.failure(failure);
      case Success(:final value):
        return Result<InvitePreview>.success(
          InvitePreview.from(value, currentUserId: _currentUserId!(), now: _now!()),
        );
    }
  }
}
