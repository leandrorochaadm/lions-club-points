import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';

/// O que o administrador da plataforma pode fazer.
///
/// **Duas frentes, e nada além delas:** os convites que trazem um clube novo
/// para a plataforma, e o socorro a um clube que se trancou para fora. O
/// administrador não administra o dia a dia de clube nenhum — quem lança
/// presença, encerra ano e troca a diretoria é o próprio clube.
///
/// Toda ação daqui fica registrada no histórico por gatilho no banco.
abstract class AdminRepository {
  /// Os clubes da plataforma. Só o administrador enxerga mais de um: a política
  /// de leitura de `club` limita todo o resto ao próprio.
  Future<Result<List<AdminClub>>> listClubs();

  /// Tudo o que a tela de detalhe mostra, numa leitura só.
  Future<Result<AdminClubDetail>> clubDetail(String clubId);

  /// Bloqueia ou desbloqueia o clube.
  ///
  /// Bloqueado: ninguém lança e o ranking sai do ar. **Nenhum dado é apagado**,
  /// e desbloquear devolve tudo como estava.
  Future<Result<void>> setBlocked({required String clubId, required bool blocked});

  /// Reabre um ano encerrado.
  ///
  /// Poder sensível: permite alterar resultado de premiação já entregue. Por
  /// isso é exclusivo do administrador e fica registrado — a data da reabertura
  /// passa a aparecer na faixa do ranking, não só no histórico.
  Future<Result<void>> reopenYear({required String clubId, required LionsYear year});

  /// Devolve o acesso a uma pessoa indicada pelo clube, quando as duas o
  /// perderam.
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  });

  /// Tira o acesso de quem ocupa o cargo.
  ///
  /// **O mandato do ano permanece**, e a conta de login continua existindo, sem
  /// clube. As duas coisas são decisão, não omissão — ver o comentário de
  /// `admin_revoke_access` na `0017`.
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role});

  /// Emite o convite de um cargo vago de um clube, por fora dele.
  ///
  /// O caminho para o clube que perdeu os dois acessos e não tem como emitir o
  /// próprio convite.
  Future<Result<PartnerInvite>> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  });

  /// Os convites de fundação já emitidos, pendentes primeiro.
  Future<Result<List<AdminInvite>>> listFounderInvites();

  /// Emite um convite de fundação, válido por trinta dias.
  ///
  /// [note] é a anotação de para quem ele vai — o que torna a lista legível
  /// meses depois.
  Future<Result<AdminInvite>> issueFounderInvite({required String note});

  /// Cancela um convite de fundação que ainda não foi usado.
  Future<Result<void>> revokeFounderInvite(String code);
}
