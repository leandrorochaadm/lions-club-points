import 'dart:math';

import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Gestão de acesso ao clube: convite do parceiro, redefinição de senha e
/// troca de pessoa no cargo. A troca publica a página pública do ano, sem
/// desfazer nada se a publicação falhar.
///
/// **É caso de uso porque decide.** Só duas pessoas lançam; o convite é do
/// cargo oposto ao de quem o emite; a senha volta a ser o login; a troca de
/// pessoa leva o mandato do ano junto. O servidor só autoriza.
///
/// Dois caminhos: com [AccessManagementRepository] decide tudo aqui e chama as
/// primitivas do PocketBase; sem ele (demo e espiões de teste) repassa aos
/// métodos de [ClubAccessRepository], sem ler sessão nem relógio. O legado sai
/// no passo 27.
class ManageAccess {
  ManageAccess(
    this._repository,
    this._now,
    this._random, {
    AccessManagementRepository? management,
    String? Function()? currentUserId,
    ClubRepository? clubs,
    PublicSnapshotPublisher? publisher,
  }) : _management = management,
       _currentUserId = currentUserId,
       _clubs = clubs,
       _publisher = publisher,
       assert(management == null || currentUserId != null);

  final ClubAccessRepository _repository;
  final DateTime Function() _now;
  final Random _random;
  final AccessManagementRepository? _management;
  final String? Function()? _currentUserId;
  final ClubRepository? _clubs;
  final PublicSnapshotPublisher? _publisher;

  /// Emite o convite do cargo oposto ao de quem chama, revogando os pendentes.
  Future<Result<PartnerInvite>> issuePartnerInvite(Club club) async {
    final management = _management;
    if (management == null) return _repository.issuePartnerInvite();

    final caller = await _caller(club);
    if (caller case Failed(:final failure)) return Result<PartnerInvite>.failure(failure);
    final (:userId, :accesses, :mine) = (caller as Success<_Caller>).value;

    final role = mine.role.opposite;
    // Cargo já ocupado: não há para quem convidar.
    if (accesses.any((a) => a.role == role)) return const Result<PartnerInvite>.failure(PermissionDenied());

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
      final saved = await management.savePartnerInvite(invite, createdBy: userId, revoke: toRevoke);
      // Código repetido: o servidor desfez o lote; sorteia outro.
      if (saved case Failed(failure: Duplicate(field: InviteCode.takenField))) continue;
      if (saved case Failed(:final failure)) return Result<PartnerInvite>.failure(failure);
      return Result<PartnerInvite>.success(
        PartnerInvite(code: invite.code, role: role, expiresAt: invite.expiresAt),
      );
    }
    return const Result<PartnerInvite>.failure(UnexpectedFailure());
  }

  /// Cancela os convites pendentes do clube.
  Future<Result<void>> revokePartnerInvite(Club club) async {
    final management = _management;
    if (management == null) return _repository.revokePartnerInvite();

    final caller = await _caller(club);
    if (caller case Failed(:final failure)) return Result<void>.failure(failure);

    final pending = await management.pendingPartnerInvites(club.id);
    if (pending case Failed(:final failure)) return Result<void>.failure(failure);
    final invites = (pending as Success<List<PartnerInvite>>).value;
    if (invites.isEmpty) return const Result<void>.success(null);

    return management.revokeInvites(invites, at: _now().toUtc());
  }

  /// Devolve o acesso do colega: a senha volta a ser o login. Devolve o login.
  Future<Result<String>> resetAccess(Club club, ClubRole role) async {
    final management = _management;
    if (management == null) return _repository.resetAccess(role);

    final caller = await _caller(club);
    if (caller case Failed(:final failure)) return Result<String>.failure(failure);
    final (:userId, :accesses, :mine) = (caller as Success<_Caller>).value;

    final target = accesses.where((a) => a.role == role).firstOrNull;
    if (target == null) return const Result<String>.failure(NotFound('esse acesso'));
    // O servidor só deixa o colega redefinir; a própria senha tem tela própria.
    if (target.authUserId == userId) return const Result<String>.failure(PermissionDenied());

    final login = await management.loginOf(target.authUserId);
    if (login case Failed(:final failure)) return Result<String>.failure(failure);
    final value = (login as Success<String>).value;

    final reset = await management.resetPassword(userId: target.authUserId, login: value);
    if (reset case Failed(:final failure)) return Result<String>.failure(failure);
    return Result<String>.success(value);
  }

  /// Troca a pessoa do cargo e leva o mandato do ano corrente junto.
  Future<Result<void>> transfer({required ClubAccess access, required String memberId}) async {
    final result = await _repository.transfer(
      accessId: access.id,
      memberId: memberId,
      authUserId: access.authUserId,
    );
    final management = _management;
    if (management == null || result is Failed<void>) return result;

    // O mandato é o que a troca muda: falha aqui é falha da transferência.
    final year = LionsYear.fromDate(_now());
    final termResult = await management.upsertTerm(
      Term(clubId: access.clubId, year: year, role: access.role, memberId: memberId),
    );
    final clubs = _clubs;
    if (termResult is Success<void> && clubs != null) {
      await PublicSnapshotRefresh.runForClub(
        _publisher,
        loadClub: clubs.currentClub,
        clubId: access.clubId,
        years: [year],
      );
    }
    return termResult;
  }

  Future<Result<_Caller>> _caller(Club club) async {
    final userId = _currentUserId!();
    if (userId == null || userId.isEmpty) return const Result<_Caller>.failure(PermissionDenied());

    final listed = await _repository.list(club.id);
    switch (listed) {
      case Failed(:final failure):
        return Result<_Caller>.failure(failure);
      case Success(:final value):
        final mine = value.where((a) => a.authUserId == userId).firstOrNull;
        if (mine == null) return const Result<_Caller>.failure(PermissionDenied());
        return Result<_Caller>.success((userId: userId, accesses: value, mine: mine));
    }
  }
}

typedef _Caller = ({String userId, List<ClubAccess> accesses, ClubAccess mine});
