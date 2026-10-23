import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';

/// Lista os convites de fundação na ordem da tela do administrador.
///
/// A ordem é regra da tela (o que ele procura é o convite em aberto) e mora
/// aqui porque depende do relógio: pendentes primeiro; dentro de cada grupo, o
/// mais novo antes; sem data de criação por último; empate pelo código, para a
/// ordem ser total.
class ListFounderInvites {
  const ListFounderInvites(this._repository, this._now);

  final AdminRepository _repository;
  final DateTime Function() _now;

  Future<Result<List<AdminInvite>>> call() async {
    final result = await _repository.listFounderInvites();
    final now = _now();
    return result.map((invites) {
      bool isPending(AdminInvite invite) => invite.statusAt(now) == AdminInviteStatus.pending;
      return [...invites]..sort((a, b) {
        final byGroup = (isPending(b) ? 1 : 0).compareTo(isPending(a) ? 1 : 0);
        if (byGroup != 0) return byGroup;
        final aDate = a.createdAt;
        final bDate = b.createdAt;
        if (aDate != null && bDate != null) {
          final byDate = bDate.compareTo(aDate);
          if (byDate != 0) return byDate;
        } else if (aDate != null || bDate != null) {
          return aDate == null ? 1 : -1;
        }
        return a.code.compareTo(b.code);
      });
    });
  }
}
