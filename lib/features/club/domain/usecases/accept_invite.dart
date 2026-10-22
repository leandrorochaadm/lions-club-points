import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Cria a conta de quem está aceitando o convite e abre a sessão dela.
typedef SignUpWithPassword =
    Future<Result<void>> Function({
      required String username,
      required String password,
    });

/// O que o aceite deixou pronto, para a tela saber para onde ir.
class AcceptedInvite {
  const AcceptedInvite({required this.needsClub});

  /// `true` quando a pessoa ainda precisa cadastrar o clube — o convite de
  /// fundador. `false` no de parceiro, que já sai vinculado e vai para o
  /// ranking.
  final bool needsClub;
}

/// Aceita um convite: confere, cria a conta e grava o vínculo.
///
/// **É caso de uso porque decide e compõe.** Decide recusando antes de criar
/// conta; compõe duas leituras e duas escritas em dois sistemas diferentes,
/// numa ordem que importa.
///
/// A ordem é esta, e cada passo existe por um motivo:
///
/// 1. `draft.problem` — o que a própria pessoa digitou errado. Vem antes de
///    tudo porque não custa rede e não deixa rastro;
/// 2. leitura do convite — o convite serve? **Antes do `signUp`**, senão uma
///    conta nasceria para um convite que a pessoa não pode usar, e ela ficaria
///    com um acesso sem clube e sem caminho;
/// 3. `signUp` — a conta, com a senha que ela escolheu;
/// 4. gravação do vínculo.
///
/// Caminho novo (com `InviteRepository`): `inviteByCode` + `InvitePreview.from`;
/// depois do `signUp`, confere `hasAccess` e o fundador pendente, monta o
/// `InviteAcceptancePlan`, envia com `claimInvite` (um batch) e, no parceiro,
/// grava o mandato com `upsertTerm` e publica a página pública do ano (sem
/// desfazer nada se falhar). Caminho legado (sem `invites`):
/// `invitePreview` + `acceptInvite(draft)`; sai no passo 27.
///
/// **Sem desfazer, e isto é a decisão central.** Se o passo 4 falhar, a conta
/// do passo 3 fica. Não é resíduo: é uma conta legítima, com senha conhecida
/// pelo dono, e o convite continua não reivindicado. A pessoa entra de novo,
/// abre o mesmo link e retoma. A máquina de desfazer que existia aqui é o que
/// apagou a conta de um usuário real.
class AcceptInvite {
  const AcceptInvite(
    this._repository,
    this._signUp, {
    InviteRepository? invites,
    String? Function()? currentUserId,
    DateTime Function()? now,
    String Function()? newId,
    PublicSnapshotPublisher? publisher,
  }) : _invites = invites,
       _currentUserId = currentUserId,
       _now = now,
       _newId = newId,
       _publisher = publisher,
       assert(invites == null || (currentUserId != null && now != null && newId != null));

  final ClubRepository _repository;
  final SignUpWithPassword _signUp;
  final InviteRepository? _invites;
  final String? Function()? _currentUserId;
  final DateTime Function()? _now;
  final String Function()? _newId;
  final PublicSnapshotPublisher? _publisher;

  Future<Result<AcceptedInvite>> call(InviteSignUp draft) {
    final invites = _invites;
    return invites == null ? _legacy(draft) : _withPlan(invites, draft);
  }

  Future<Result<AcceptedInvite>> _withPlan(InviteRepository invites, InviteSignUp draft) async {
    if (draft.problem case final problem?) {
      return Result<AcceptedInvite>.failure(problem);
    }

    final ClubInvite? invite;
    switch (await invites.inviteByCode(draft.code)) {
      case Failed(:final failure):
        return Result<AcceptedInvite>.failure(failure);
      case Success(:final value):
        invite = value;
    }

    final preview = InvitePreview.from(invite, currentUserId: _currentUserId!(), now: _now!());
    // Vale para os quatro estados que não são `valid`: nenhum cria conta.
    if (invite == null || !preview.canSignUp) {
      return const Result<AcceptedInvite>.failure(InvalidInvite());
    }

    // Vale o `kind` do servidor, não o do rascunho.
    final ClubRole role;
    if (invite.kind == InviteKind.founder) {
      final chosen = draft.role;
      if (chosen == null) {
        return const Result<AcceptedInvite>.failure(
          ValidationFailure(S.requiredField, field: InviteSignUpFields.role),
        );
      }
      role = chosen;
    } else {
      final fixed = invite.role;
      if (fixed == null || invite.clubId == null) {
        return const Result<AcceptedInvite>.failure(InvalidInvite());
      }
      role = fixed;
    }

    final session = await _signUp(username: draft.login, password: draft.password);
    if (session case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    // O `signUp` abre a sessão; sem id depois dele, algo está errado.
    final userId = _currentUserId();
    if (userId == null) return const Result<AcceptedInvite>.failure(UnexpectedFailure());

    switch (await invites.hasAccess()) {
      case Failed(:final failure):
        return Result<AcceptedInvite>.failure(failure);
      case Success(:final value) when value:
        return const Result<AcceptedInvite>.failure(AccountHasClub());
      case Success():
        break;
    }

    switch (await invites.myClaimedInvites()) {
      case Failed(:final failure):
        return Result<AcceptedInvite>.failure(failure);
      case Success(:final value) when FounderInvite.from(value).pending:
        return const Result<AcceptedInvite>.failure(AccountHasClub());
      case Success():
        break;
    }

    final plan = _buildPlan(invite, draft, role, userId);
    // A conta fica se o envio falhar: ver "Sem desfazer" acima.
    if (await invites.claimInvite(plan) case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    // O mandato fica fora do batch (a chave única pode já existir). Se falhar,
    // o acesso já tira a pessoa do ranking do ano corrente; o erro é ignorado.
    if (plan.term case final term?) {
      await invites.upsertTerm(term);
      await PublicSnapshotRefresh.runForClub(
        _publisher,
        loadClub: _repository.currentClub,
        clubId: invite.clubId!,
        years: [term.year],
      );
    }

    return Result<AcceptedInvite>.success(AcceptedInvite(needsClub: preview.needsClub));
  }

  InviteAcceptancePlan _buildPlan(ClubInvite invite, InviteSignUp draft, ClubRole role, String userId) {
    final moment = _now!();
    final name = Member.splitFullName(draft.fullName)!;
    final claimed = invite.copyWith(
      role: role,
      claimedAt: moment.toUtc(),
      claimedBy: userId,
      firstName: name.firstName,
      lastName: name.lastName,
      whatsApp: draft.login,
    );
    if (invite.kind == InviteKind.founder) return InviteAcceptancePlan(claimed: claimed);

    final clubId = invite.clubId!;
    final member = Member(
      id: _newId!(),
      clubId: clubId,
      firstName: name.firstName,
      lastName: name.lastName,
    );
    final access = ClubAccess(
      id: _newId(),
      clubId: clubId,
      role: role,
      memberId: member.id,
      memberName: member.fullName,
      authUserId: userId,
    );
    final isPresident = role == ClubRole.president;
    return InviteAcceptancePlan(
      claimed: claimed,
      access: access,
      member: member,
      term: Term(clubId: clubId, year: LionsYear.fromDate(moment), role: role, memberId: member.id),
      clubOfficerUpdate: Club(
        id: clubId,
        name: invite.clubName ?? '',
        city: '',
        state: '',
        division: '',
        district: '',
        cnpj: '',
        address: '',
        presidentName: isPresident ? member.fullName : '',
        presidentWhatsApp: isPresident ? draft.login : '',
        secretaryName: isPresident ? '' : member.fullName,
        secretaryWhatsApp: isPresident ? '' : draft.login,
        slug: '',
      ),
    );
  }

  Future<Result<AcceptedInvite>> _legacy(InviteSignUp draft) async {
    if (draft.problem case final problem?) {
      return Result<AcceptedInvite>.failure(problem);
    }

    final InvitePreview confirmed;
    switch (await _repository.invitePreview(draft.code)) {
      case Failed(:final failure):
        return Result<AcceptedInvite>.failure(failure);
      case Success(:final value):
        confirmed = value;
    }

    // Vale para os **quatro** estados que não são `valid`, e não só para
    // `unknown`: vencido, já usado e já usado por mim também não criam conta.
    // A tela distingue os quatro para dizer a coisa certa; aqui a consequência
    // é a mesma.
    if (!confirmed.canSignUp) {
      return const Result<AcceptedInvite>.failure(InvalidInvite());
    }

    // No convite de parceiro o cargo vem do convite, e o do rascunho é
    // descartado. O banco faz o mesmo — isto é o espelho em Dart, para que a
    // tela nunca acredite ter escolhido algo que não escolheu.
    final effective = confirmed.role == null ? draft : draft.copyWith(role: confirmed.role);

    final session = await _signUp(
      username: effective.login,
      password: effective.password,
    );
    if (session case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    final accepted = await _repository.acceptInvite(effective);
    if (accepted case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    return Result<AcceptedInvite>.success(
      AcceptedInvite(needsClub: confirmed.needsClub),
    );
  }
}
