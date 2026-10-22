import 'dart:math';

import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';

/// Ações do administrador sobre acessos e convites.
///
/// **É caso de uso porque decide.** Cargo ocupado recusa convite; restaurar
/// acesso grava o mandato do ano e revoga o convite pendente do cargo; revogar
/// acesso revoga também o convite que o gerou, senão a pessoa volta pela API; o
/// mandato do ano fica. Convite de cargo ocupado é recusado antes de a pessoa
/// criar conta. O servidor só autoriza.
///
/// Dois caminhos: com [AdminManagementRepository] decide tudo aqui e chama as
/// primitivas do PocketBase; sem ele (fake das telas e demo) repassa aos
/// métodos de [AdminRepository], sem ler relógio nem sorteio. O legado some no
/// passo 27.
///
/// Restaurar e revogar acesso publicam a página pública do ano em andamento.
/// O superuser publica por cima das regras do servidor; o clube vem do detalhe,
/// porque a assinatura só tem o id.
class AdminActions {
  const AdminActions(
    this._repository,
    this._now,
    this._random, {
    AdminManagementRepository? management,
    PublicSnapshotPublisher? publisher,
  }) : _management = management,
       _publisher = publisher;

  final AdminRepository _repository;
  final DateTime Function() _now;
  final Random _random;
  final AdminManagementRepository? _management;
  final PublicSnapshotPublisher? _publisher;

  /// Aponta o cargo para outro associado e grava o mandato do ano corrente.
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) async {
    final management = _management;
    if (management == null) {
      return _repository.restoreAccess(clubId: clubId, role: role, memberId: memberId, authUserId: authUserId);
    }

    final saved = await management.saveAccess(
      clubId: clubId,
      role: role,
      memberId: memberId,
      authUserId: authUserId,
    );
    if (saved case Failed(:final failure)) return Result<void>.failure(failure);

    final term = await management.upsertTerm(
      Term(clubId: clubId, year: LionsYear.fromDate(_now()), role: role, memberId: memberId),
    );
    if (term case Failed(:final failure)) return Result<void>.failure(failure);

    final pending = await management.pendingPartnerInvites(clubId);
    if (pending case Failed(:final failure)) return Result<void>.failure(failure);
    final codes = [
      for (final invite in (pending as Success<List<PartnerInvite>>).value)
        if (invite.role == role) invite.code,
    ];
    final Result<void> result = codes.isEmpty
        ? const Result<void>.success(null)
        : await management.revokeInvites(codes, at: _now().toUtc());
    if (result is Success<void>) await _publish(clubId);
    return result;
  }

  Future<void> _publish(String clubId) => PublicSnapshotRefresh.runForClub(
    _publisher,
    loadClub: () async => (await _repository.clubDetail(clubId)).map((d) => d.club),
    clubId: clubId,
    years: [LionsYear.fromDate(_now())],
  );

  /// Tira o acesso do cargo e revoga os convites que serviriam de prova.
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role}) async {
    final management = _management;
    if (management == null) return _repository.revokeAccess(clubId: clubId, role: role);

    final slotResult = await management.accessSlot(clubId: clubId, role: role);
    if (slotResult case Failed(:final failure)) return Result<void>.failure(failure);
    final slot = (slotResult as Success<AdminAccessSlot?>).value;
    if (slot == null) return const Result<void>.failure(NotFound('ninguém ocupando esse cargo'));

    final claimed = await management.claimedInviteCodes(clubId: clubId, role: role);
    if (claimed case Failed(:final failure)) return Result<void>.failure(failure);

    final removed = await management.removeAccess(
      slot,
      at: _now().toUtc(),
      alsoRevoke: [
        for (final code in (claimed as Success<List<String>>).value)
          if (code != slot.inviteCode) code,
      ],
    );
    if (removed is Success<void>) await _publish(clubId);
    return removed;
  }

  /// Emite o convite de um cargo vago, revogando os pendentes do clube.
  Future<Result<PartnerInvite>> issuePartnerInvite({required Club club, required ClubRole role}) async {
    final management = _management;
    if (management == null) return _repository.issuePartnerInvite(clubId: club.id, role: role);

    final slot = await management.accessSlot(clubId: club.id, role: role);
    if (slot case Failed(:final failure)) return Result<PartnerInvite>.failure(failure);
    // Cargo já ocupado: não há para quem convidar.
    if ((slot as Success<AdminAccessSlot?>).value != null) {
      return const Result<PartnerInvite>.failure(PermissionDenied());
    }

    final pending = await management.pendingPartnerInvites(club.id);
    if (pending case Failed(:final failure)) return Result<PartnerInvite>.failure(failure);
    final toRevoke = (pending as Success<List<PartnerInvite>>).value;

    for (var attempt = 1; attempt <= InviteCode.maxGenerationAttempts; attempt++) {
      final utc = _now().toUtc();
      final invite = ClubInvite(
        code: InviteCode.generate(_random),
        kind: InviteKind.partner,
        role: role,
        clubId: club.id,
        clubName: club.name,
        expiresAt: utc.add(InviteCode.partnerValidity),
        createdAt: utc,
      );
      final saved = await management.savePartnerInvite(invite, revoke: toRevoke);
      // Código repetido: o servidor desfez o lote; sorteia outro.
      if (saved case Failed(failure: Duplicate(field: InviteCode.takenField))) continue;
      if (saved case Failed(:final failure)) return Result<PartnerInvite>.failure(failure);
      return Result<PartnerInvite>.success(
        PartnerInvite(code: invite.code, role: role, expiresAt: invite.expiresAt),
      );
    }
    return const Result<PartnerInvite>.failure(UnexpectedFailure());
  }

  /// Emite um convite de fundação, válido por trinta dias.
  Future<Result<AdminInvite>> issueFounderInvite({required String note}) async {
    final management = _management;
    if (management == null) return _repository.issueFounderInvite(note: note);

    final trimmed = note.trim();
    final storedNote = trimmed.isEmpty ? null : trimmed;

    for (var attempt = 1; attempt <= InviteCode.maxGenerationAttempts; attempt++) {
      final utc = _now().toUtc();
      final invite = ClubInvite(
        code: InviteCode.generate(_random),
        kind: InviteKind.founder,
        note: storedNote,
        expiresAt: utc.add(InviteCode.founderValidity),
        createdAt: utc,
      );
      final saved = await management.createFounderInvite(invite);
      if (saved case Failed(failure: Duplicate(field: InviteCode.takenField))) continue;
      if (saved case Failed(:final failure)) return Result<AdminInvite>.failure(failure);
      return Result<AdminInvite>.success(
        AdminInvite(code: invite.code, note: storedNote, createdAt: utc, expiresAt: invite.expiresAt),
      );
    }
    return const Result<AdminInvite>.failure(UnexpectedFailure());
  }

  /// Cancela um convite de fundação que ainda não foi usado nem cancelado.
  Future<Result<void>> revokeFounderInvite(String code) async {
    final management = _management;
    if (management == null) return _repository.revokeFounderInvite(code);

    final found = await management.inviteByCode(code);
    if (found case Failed(:final failure)) return Result<void>.failure(failure);
    final invite = (found as Success<ClubInvite?>).value;
    if (invite == null || invite.kind != InviteKind.founder || invite.isClaimed || invite.isRevoked) {
      return const Result<void>.failure(InvalidInvite());
    }
    // Vencido e não reivindicado pode ser cancelado, como no SQL.
    return management.revokeInvites([invite.code], at: _now().toUtc());
  }
}
