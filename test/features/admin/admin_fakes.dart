import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Repositório de mentira da área do administrador.
///
/// `implements`, e não um mock gerado: a implementação real recebe um
/// datasource no construtor, que este teste nunca deveria tocar. `implements`
/// exige só as assinaturas públicas, sem invocar construtor nenhum.
///
/// Cada método guarda o que recebeu, para o teste afirmar **o que foi pedido ao
/// repositório** — que é a fronteira da tela — em vez de espiar estado interno.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({
    this.clubs = const [],
    this.invites = const [],
    this.detail,
  });

  List<AdminClub> clubs;
  List<AdminInvite> invites;
  AdminClubDetail? detail;

  /// Respostas sob medida, para o teste de falha.
  Result<void> Function()? onSetBlocked;
  Result<void> Function()? onReopenYear;
  Result<void> Function()? onRevokeAccess;
  Result<AdminInvite> Function()? onIssueFounderInvite;

  ({String clubId, bool blocked})? blocked;
  ({String clubId, LionsYear year})? reopened;
  ({String clubId, ClubRole role})? revokedAccess;
  ({String clubId, ClubRole role, String memberId, String authUserId})? restored;
  ({String clubId, ClubRole role})? issuedPartner;
  String? issuedNote;
  String? revokedInviteCode;

  @override
  Future<Result<List<AdminClub>>> listClubs() async => Result<List<AdminClub>>.success(clubs);

  /// Quantas vezes a lista foi buscada.
  ///
  /// É como se prova que o `ref.invalidate` aconteceu. Importa porque ele
  /// vinha **depois** da cópia: quando o navegador recusava a área de
  /// transferência, a exceção o levava junto e a lista não mostrava o convite
  /// que acabara de ser criado.
  int listInvitesCalls = 0;

  @override
  Future<Result<List<AdminInvite>>> listFounderInvites() async {
    listInvitesCalls++;
    return Result<List<AdminInvite>>.success(invites);
  }

  @override
  Future<Result<AdminClubDetail>> clubDetail(String clubId) async => detail == null
      ? const Result<AdminClubDetail>.failure(NotFound('o clube'))
      : Result<AdminClubDetail>.success(detail!);

  @override
  Future<Result<void>> setBlocked({required String clubId, required bool blocked}) async {
    this.blocked = (clubId: clubId, blocked: blocked);
    return onSetBlocked?.call() ?? const Result<void>.success(null);
  }

  @override
  Future<Result<void>> reopenYear({required String clubId, required LionsYear year}) async {
    reopened = (clubId: clubId, year: year);
    return onReopenYear?.call() ?? const Result<void>.success(null);
  }

  @override
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role}) async {
    revokedAccess = (clubId: clubId, role: role);
    return onRevokeAccess?.call() ?? const Result<void>.success(null);
  }

  @override
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) async {
    restored = (clubId: clubId, role: role, memberId: memberId, authUserId: authUserId);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  }) async {
    issuedPartner = (clubId: clubId, role: role);
    return Result<PartnerInvite>.success(
      PartnerInvite(
        code: 'LIONS-NOVO01',
        role: role,
        expiresAt: DateTime(2026, 8, 9),
      ),
    );
  }

  @override
  Future<Result<AdminInvite>> issueFounderInvite({required String note}) async {
    issuedNote = note;
    return onIssueFounderInvite?.call() ??
        Result<AdminInvite>.success(
          AdminInvite(
            code: 'LIONS-NOVO02',
            note: note,
            createdAt: DateTime(2026, 8, 2),
            expiresAt: DateTime(2026, 9),
          ),
        );
  }

  @override
  Future<Result<void>> revokeFounderInvite(String code) async {
    revokedInviteCode = code;
    return const Result<void>.success(null);
  }
}

// ── Massa comum ────────────────────────────────────────────────────────────

const clubeModelo = AdminClub(
  id: 'c1',
  name: 'Lions Clube Modelo',
  state: 'RO',
  memberCount: 42,
  isBlocked: false,
);

const clubeBloqueado = AdminClub(
  id: 'c2',
  name: 'Lions Clube Bloqueado',
  state: 'SP',
  memberCount: 10,
  isBlocked: true,
);

const clubCompleto = Club(
  id: 'c1',
  name: 'Lions Clube Modelo',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'C',
  district: 'LD-6',
  cnpj: '12345678000199',
  address: 'Av. Marechal Rondon, 1000',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-clube-modelo-7k2m',
);

const membroAna = Member(
  id: 'm1',
  clubId: 'c1',
  firstName: 'Ana',
  lastName: 'Souza',
);

const acessoPresidente = AdminAccess(
  role: ClubRole.president,
  memberId: 'm9',
  memberName: 'Maria Silva',
  authUserId: 'u9',
  identity: '69999990001',
);

/// Detalhe com o presidente ocupado e o secretário **vago** — as duas metades
/// da tela de acessos aparecem de uma vez.
AdminClubDetail detalhePadrao({
  List<LionsYear> closedYears = const [],
  PartnerInvite? pendingPartnerInvite,
  bool blocked = false,
}) => AdminClubDetail(
  club: blocked ? clubCompleto.copyWith(blockedAt: DateTime(2026, 7)) : clubCompleto,
  accesses: const [acessoPresidente],
  members: const [membroAna],
  closedYears: closedYears,
  pendingPartnerInvite: pendingPartnerInvite,
);
