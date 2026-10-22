import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';

/// O que o administrador da plataforma pode fazer.
///
/// **Duas frentes, e nada além delas:** os convites que trazem um clube novo
/// para a plataforma, e o socorro a um clube que se trancou para fora. O
/// administrador não administra o dia a dia de clube nenhum — quem lança
/// presença, encerra ano e troca a diretoria é o próprio clube.
abstract class AdminRepository {
  /// Os clubes da plataforma. Só a sessão de superuser lê esta lista.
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
  ///
  /// Caminho legado: produção passa pelo `AdminActions` com
  /// `AdminManagementRepository`; sai no passo 27.
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  });

  /// Tira o acesso de quem ocupa o cargo.
  ///
  /// **O mandato do ano permanece**, e a conta de login continua existindo, sem
  /// clube. As duas coisas são decisão, não omissão — ver
  /// `AdminActions.revokeAccess`.
  ///
  /// Caminho legado: produção passa pelo `AdminActions` com
  /// `AdminManagementRepository`; sai no passo 27.
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role});

  /// Emite o convite de um cargo vago de um clube, por fora dele.
  ///
  /// O caminho para o clube que perdeu os dois acessos e não tem como emitir o
  /// próprio convite.
  ///
  /// Caminho legado: produção passa pelo `AdminActions` com
  /// `AdminManagementRepository`; sai no passo 27.
  Future<Result<PartnerInvite>> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  });

  /// Os convites de fundação já emitidos, sem ordem garantida; quem ordena para a
  /// tela é `ListFounderInvites`.
  Future<Result<List<AdminInvite>>> listFounderInvites();

  /// Emite um convite de fundação, válido por trinta dias.
  ///
  /// [note] é a anotação de para quem ele vai — o que torna a lista legível
  /// meses depois.
  ///
  /// Caminho legado: produção passa pelo `AdminActions` com
  /// `AdminManagementRepository`; sai no passo 27.
  Future<Result<AdminInvite>> issueFounderInvite({required String note});

  /// Cancela um convite de fundação que ainda não foi usado.
  ///
  /// Caminho legado: produção passa pelo `AdminActions` com
  /// `AdminManagementRepository`; sai no passo 27.
  Future<Result<void>> revokeFounderInvite(String code);
}

/// Acesso de um cargo do clube: [accessId] é o registro `club_access` e
/// [inviteCode] o código `LIONS-XXXXXX` do convite que gerou o acesso (`null`
/// nos acessos migrados sem convite).
typedef AdminAccessSlot = ({String accessId, String? inviteCode});

/// Primitivas do administrador: escritas e leituras prontas.
///
/// Quem decide cargo, prazo e alvo é o `AdminActions`; o servidor só autoriza.
abstract interface class AdminManagementRepository {
  /// Acesso do cargo; vago → `null`.
  Future<Result<AdminAccessSlot?>> accessSlot({required String clubId, required ClubRole role});

  /// Atualiza ou cria o acesso por `(club, role)`.
  Future<Result<void>> saveAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  });

  /// Convites parceiros do clube e cargo, reivindicados e não revogados.
  Future<Result<List<String>>> claimedInviteCodes({required String clubId, required ClubRole role});

  /// Um batch: apaga o acesso, revoga o convite dele e os de [alsoRevoke].
  Future<Result<void>> removeAccess(
    AdminAccessSlot slot, {
    required DateTime at,
    List<String> alsoRevoke = const [],
  });

  /// Atualiza ou cria o mandato por `(club, lions_year, role)`.
  Future<Result<void>> upsertTerm(Term term);

  /// Convites parceiros não reivindicados e não revogados, vencidos inclusos.
  Future<Result<List<PartnerInvite>>> pendingPartnerInvites(String clubId);

  /// Um batch; id repetido → `Duplicate(field: InviteCode.takenField)`.
  Future<Result<void>> savePartnerInvite(ClubInvite invite, {List<PartnerInvite> revoke = const []});

  /// Id repetido → `Duplicate(field: InviteCode.takenField)`.
  Future<Result<void>> createFounderInvite(ClubInvite invite);

  /// Convite inexistente → `null`.
  Future<Result<ClubInvite?>> inviteByCode(String code);

  /// Lista vazia → sucesso sem pedido.
  Future<Result<void>> revokeInvites(List<String> codes, {required DateTime at});
}
