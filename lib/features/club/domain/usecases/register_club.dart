import 'dart:math';

import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/default_activity_types.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Cadastra o clube de quem já entrou pelo convite.
///
/// **Não cria conta nenhuma, e é aí que está a mudança.** Antes, este caso de
/// uso abria a sessão do presidente no provedor de autenticação e só então
/// chamava o banco — dois sistemas sem transação em comum. Quando a segunda
/// escrita falhava, a conta ficava para trás, e o remédio era apagá-la: código
/// que chegou a apagar a conta de um usuário real por engano.
///
/// Agora a conta já existe quando esta chamada acontece. Ela nasceu na etapa
/// anterior, deliberada, e o convite reivindicado é o que autoriza o cadastro.
/// **Não há nada a desfazer**: o servidor grava tudo num lote só, ou nada. Uma
/// falha aqui deixa a pessoa exatamente onde estava, com a conta em pé e o
/// convite ainda utilizável, e ela tenta de novo.
///
/// Continua sendo caso de uso porque **decide** e porque **compõe**. Com
/// `invites`, a ordem das recusas é: UF inválida (sem rede) → sem sessão → conta
/// que já tem acesso → sem convite de fundador pendente → convite sem cargo ou
/// sem contato. Depois monta o [ClubRegistrationPlan] inteiro (ids, slug, 11
/// tipos padrão, mandato do fundador e convite do parceiro) e o envia. Se o
/// código do convite sorteado já existir, monta o plano de novo, até
/// [InviteCode.maxGenerationAttempts] vezes. Sem `invites`, segue o caminho
/// legado (`register`); sai no passo 27.
class RegisterClub {
  const RegisterClub(
    this._repository,
    this._slugGenerator, {
    InviteRepository? invites,
    String? Function()? currentUserId,
    DateTime Function()? now,
    Random? random,
    String Function()? newId,
  }) : _invites = invites,
       _currentUserId = currentUserId,
       _now = now,
       _random = random,
       _newId = newId,
       assert(invites == null || (currentUserId != null && now != null && random != null && newId != null));

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;
  final InviteRepository? _invites;
  final String? Function()? _currentUserId;
  final DateTime Function()? _now;
  final Random? _random;
  final String Function()? _newId;

  Future<Result<ClubRegistration>> call(ClubDraft draft) async {
    if (draft.problem case final problem?) {
      return Result<ClubRegistration>.failure(problem);
    }

    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(
      cnpj: Fmt.digits(draft.cnpj),
      state: draft.state.trim().toUpperCase(),
    );

    final invites = _invites;
    if (invites == null) {
      return _repository.register(
        draft: normalized,
        slug: _slugGenerator(draft.name),
      );
    }
    return _withPlan(invites, normalized);
  }

  Future<Result<ClubRegistration>> _withPlan(InviteRepository invites, ClubDraft draft) async {
    final userId = _currentUserId!();
    if (userId == null || userId.isEmpty) return const Result<ClubRegistration>.failure(PermissionDenied());

    switch (await invites.hasAccess()) {
      case Failed(:final failure):
        return Result<ClubRegistration>.failure(failure);
      case Success(:final value) when value:
        return const Result<ClubRegistration>.failure(AccountHasClub());
      case Success():
        break;
    }

    final ClubInvite? pending;
    switch (await invites.myClaimedInvites()) {
      case Failed(:final failure):
        return Result<ClubRegistration>.failure(failure);
      case Success(:final value):
        pending = FounderInvite.pendingOf(value);
    }
    if (pending == null || pending.role == null) return const Result<ClubRegistration>.failure(InvalidInvite());

    final ClubInvite founderInvite;
    switch (await invites.withContact(pending)) {
      case Failed(:final failure):
        return Result<ClubRegistration>.failure(failure);
      case Success(:final value):
        founderInvite = value;
    }
    if (_isBlank(founderInvite.firstName) || _isBlank(founderInvite.lastName) || _isBlank(founderInvite.whatsApp)) {
      return const Result<ClubRegistration>.failure(InvalidInvite());
    }

    for (var attempt = 1; attempt <= InviteCode.maxGenerationAttempts; attempt++) {
      final result = await invites.registerClub(_buildPlan(draft, founderInvite, userId));
      // Código repetido: o servidor desfez o lote; sorteia tudo de novo.
      if (result case Failed(failure: Duplicate(field: InviteCode.takenField))) continue;
      return result;
    }
    return const Result<ClubRegistration>.failure(UnexpectedFailure());
  }

  ClubRegistrationPlan _buildPlan(ClubDraft draft, ClubInvite founderInvite, String userId) {
    final moment = _now!();
    final utc = moment.toUtc();
    final role = founderInvite.role!;
    final firstName = founderInvite.firstName!.trim();
    final lastName = founderInvite.lastName!.trim();
    final whatsApp = founderInvite.whatsApp!;
    final fullName = '$firstName $lastName';
    final isPresident = role == ClubRole.president;

    final club = Club(
      id: _newId!(),
      name: draft.name,
      city: draft.city,
      state: draft.state,
      division: draft.division,
      district: draft.district,
      cnpj: draft.cnpj,
      address: draft.address,
      presidentName: isPresident ? fullName : '',
      presidentWhatsApp: isPresident ? whatsApp : '',
      secretaryName: isPresident ? '' : fullName,
      secretaryWhatsApp: isPresident ? '' : whatsApp,
      slug: _slugGenerator(draft.name),
    );
    final founder = Member(id: _newId(), clubId: club.id, firstName: firstName, lastName: lastName);
    final access = ClubAccess(
      id: _newId(),
      clubId: club.id,
      role: role,
      memberId: founder.id,
      memberName: founder.fullName,
      authUserId: userId,
    );
    return ClubRegistrationPlan(
      club: club,
      founderInvite: founderInvite,
      founder: founder,
      access: access,
      term: Term(clubId: club.id, year: LionsYear.fromDate(moment), role: role, memberId: founder.id),
      defaultTypes: [
        for (final type in DefaultActivityTypes.all)
          ActivityType(
            id: _newId(),
            clubId: club.id,
            name: type.name,
            defaultPoints: type.points,
            description: type.description,
          ),
      ],
      partnerInvite: ClubInvite(
        code: InviteCode.generate(_random!),
        kind: InviteKind.partner,
        role: role.opposite,
        clubId: club.id,
        clubName: club.name,
        expiresAt: utc.add(InviteCode.partnerValidity),
        createdAt: utc,
      ),
    );
  }

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;
}
