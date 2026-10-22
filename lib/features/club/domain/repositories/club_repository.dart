import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';

/// Contrato de acesso aos dados do clube. A implementação vive em `data/`.
abstract interface class ClubRepository {
  /// O que se sabe de um convite antes de qualquer conta existir.
  ///
  /// Alcançável **sem sessão**: quem abre o link recebido ainda não tem conta.
  /// Nunca falha por convite ruim — devolve um estado, e é a tela que decide o
  /// que dizer sobre cada um dos cinco.
  ///
  /// Caminho legado: produção usa [InviteRepository]; sai no passo 27.
  Future<Result<InvitePreview>> invitePreview(String code);

  /// Reivindica o convite para a conta da sessão, gravando nome, WhatsApp e
  /// cargo na linha dele.
  ///
  /// No convite de parceiro, cria também o associado e o vínculo de acesso, na
  /// mesma transação. No de fundador não cria nada além do carimbo: o clube
  /// ainda não existe, e quem o cria é [register].
  ///
  /// Caminho legado: produção usa [InviteRepository]; sai no passo 27.
  Future<Result<void>> acceptInvite(InviteSignUp draft);

  /// Se a conta da sessão tem um convite de fundador em mãos.
  ///
  /// É a mesma condição que [register] vai cobrar no servidor, perguntada
  /// **antes** — para a interface parar de oferecer o cadastro a quem seria
  /// recusado depois de sete campos preenchidos.
  ///
  /// Informa; não autoriza. Quem recusa continua sendo o banco.
  ///
  /// Caminho legado: produção usa [InviteRepository]; sai no passo 27.
  Future<Result<FounderInvite>> founderInvite();

  /// Cadastra o clube de quem já reivindicou um convite de fundador.
  ///
  /// Caminho legado: produção usa [InviteRepository.registerClub]; sai no
  /// passo 27.
  ///
  /// O [slug] chega pronto: gerá-lo é decisão do domínio, não da consulta.
  ///
  /// **Não recebe dados de pessoa.** Quem é o fundador, qual o cargo dele e
  /// qual o WhatsApp vêm da linha do convite, gravados quando ele o aceitou —
  /// e não de um formulário que ele poderia preencher com o nome de outro.
  ///
  /// A resposta traz o convite do cargo oposto, emitido na mesma transação: é
  /// o que o fundador vai copiar e mandar. Ver `ClubRegistration`.
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  });

  /// Clube da sessão, resolvido pelo vínculo do usuário — nunca pelo slug da
  /// barra de endereço.
  Future<Result<Club>> currentClub();

  /// Clube pelo endereço público, lido da cópia pública publicada pelo clube.
  /// Slug inexistente, clube bloqueado e cópia ainda não publicada dão a mesma
  /// resposta ([NotFound]): o ranking sai do ar sem revelar nada.
  Future<Result<Club>> bySlug(String slug);

  /// Anos leonísticos com participação lançada — os únicos que o filtro oferece.
  /// Inclusive anos só com participações canceladas; sem repetição, do mais
  /// novo ao mais antigo.
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId);

  /// Idem, pelo endereço público, lido da cópia pública publicada pelo clube.
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug);

  /// Estado de um ano: aberto, encerrado ou reaberto.
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year);

  /// Idem, pelo endereço público, lido da cópia pública publicada pelo clube —
  /// a faixa de resultado oficial aparece para quem abre o link.
  Future<Result<YearStatus>> publicYearStatus(String slug, LionsYear year);

  /// Encerra o ano: o ranking vira resultado oficial e a escrita trava.
  Future<Result<void>> closeYear(String clubId, LionsYear year);
}

/// Contrato do convite no PocketBase: leituras cruas e escritas prontas.
///
/// Quem decide é o caso de uso; o servidor só autoriza.
abstract interface class InviteRepository {
  /// Inexistente, revogado-e-oculto ou usado por outro → `Success(null)`.
  Future<Result<ClubInvite?>> inviteByCode(String code);

  /// Convites reivindicados pela conta da sessão. Sem sessão → `Success([])`.
  Future<Result<List<ClubInvite>>> myClaimedInvites();

  /// A conta da sessão já é dirigente de algum clube.
  Future<Result<bool>> hasAccess();

  /// Envia o aceite num batch. Recusa do servidor → `InvalidInvite`.
  Future<Result<void>> claimInvite(InviteAcceptancePlan plan);

  /// Busca → atualiza ou cria o mandato por (clube, ano, cargo).
  Future<Result<void>> upsertTerm(Term term);

  /// O convite com nome e WhatsApp de quem o aceitou. Contato inexistente → o
  /// mesmo convite, sem nome nem WhatsApp.
  Future<Result<ClubInvite>> withContact(ClubInvite invite);

  /// Envia o cadastro do clube num batch único.
  ///
  /// O plano chega pronto; o repositório não decide nada. CNPJ repetido →
  /// `Duplicate` no campo `cnpj`; código de convite repetido →
  /// `Duplicate(field: InviteCode.takenField)`; convite de fundador já usado em
  /// outro cadastro → `InvalidInvite`.
  Future<Result<ClubRegistration>> registerClub(ClubRegistrationPlan plan);
}

/// Contrato de administração dos acessos ao clube.
abstract interface class ClubAccessRepository {
  /// Quem tem acesso hoje — no máximo duas pessoas.
  Future<Result<List<ClubAccess>>> list(String clubId);

  /// Convite pendente do outro dirigente, ou `null` se não há nenhum.
  ///
  /// Vencido **continua vindo**: é o que permite à tela dizer "o convite
  /// venceu, emita outro" em vez de "ninguém foi convidado ainda", que seria
  /// falso.
  Future<Result<PartnerInvite?>> partnerInvite();

  /// Emite o convite do cargo oposto, revogando o pendente que houver.
  ///
  /// Substitui o antigo `grant`, que criava a conta da outra pessoa na hora,
  /// com o WhatsApp dela como senha. Quem cria o vínculo agora é o próprio
  /// aceite, no servidor, quando ela escolhe a senha dela.
  ///
  /// Caminho legado: produção passa pelo `ManageAccess` com
  /// [AccessManagementRepository]; sai no passo 27.
  Future<Result<PartnerInvite>> issuePartnerInvite();

  /// Cancela o convite pendente. O código deixa de servir na hora — é a saída
  /// para quando o link vai parar na conversa errada.
  ///
  /// Caminho legado: produção passa pelo `ManageAccess` com
  /// [AccessManagementRepository]; sai no passo 27.
  Future<Result<void>> revokePartnerInvite();

  /// Troca a pessoa que ocupa o cargo, na virada da diretoria.
  ///
  /// Caminho legado: produção passa pelo `ManageAccess` com
  /// [AccessManagementRepository]; sai no passo 27.
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  });

  /// Redefine a senha da outra pessoa do clube, sem acionar o administrador da
  /// plataforma.
  /// Devolve o acesso a quem perdeu a senha.
  ///
  /// A senha volta a ser o **login da pessoa**, que é o WhatsApp dela, e a
  /// conta é remarcada como senha inicial: ela entra com o número e o sistema
  /// exige uma senha nova na hora. Devolve esse login, para a tela poder
  /// mostrar a mensagem pronta.
  ///
  /// Não há nada a comunicar além do que a pessoa já sabe — e é isso que
  /// permite ao clube resolver sozinho, "no mesmo dia", sem acionar o
  /// administrador da plataforma.
  ///
  /// Caminho legado: produção passa pelo `ManageAccess` com
  /// [AccessManagementRepository]; sai no passo 27.
  Future<Result<String>> resetAccess(ClubRole role);
}

/// Escritas prontas da gestão de acesso no PocketBase.
///
/// Quem decide cargo, prazo e alvo é o caso de uso `ManageAccess`; o servidor
/// só autoriza.
abstract interface class AccessManagementRepository {
  /// Convites de parceiro não reivindicados e não revogados, vencidos inclusos.
  Future<Result<List<PartnerInvite>>> pendingPartnerInvites(String clubId);

  /// Grava o convite e revoga os [revoke] num único batch. Código repetido →
  /// `Duplicate(field: InviteCode.takenField)`.
  Future<Result<void>> savePartnerInvite(
    ClubInvite invite, {
    required String createdBy,
    List<PartnerInvite> revoke = const [],
  });

  /// Revoga os convites em [at]. Lista vazia → sucesso, sem pedido.
  Future<Result<void>> revokeInvites(
    List<PartnerInvite> invites, {
    required DateTime at,
  });

  /// Busca → atualiza ou cria o mandato por (clube, ano, cargo).
  Future<Result<void>> upsertTerm(Term term);

  /// Login da conta: o texto do e-mail antes do `@`. Inexistente → `NotFound`.
  Future<Result<String>> loginOf(String userId);

  /// A senha vira o [login] e a conta é remarcada como senha inicial.
  Future<Result<void>> resetPassword({
    required String userId,
    required String login,
  });
}

/// Lista de todos os clubes, para a ferramenta de publicação dos retratos.
///
/// Só faz sentido com sessão de superusuário: para o dirigente, a API Rule de
/// `club` devolve apenas o próprio clube.
abstract interface class ClubDirectoryRepository {
  /// Todos os clubes, inclusive bloqueados, ordenados por nome.
  Future<Result<List<Club>>> allClubs();
}
