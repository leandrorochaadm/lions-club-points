import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';

/// Contrato de acesso aos dados do clube. A implementação vive em `data/`.
abstract interface class ClubRepository {
  /// Cadastra o clube e vincula quem preencheu como presidente.
  ///
  /// O [slug] chega pronto: gerá-lo é decisão do domínio, não da consulta.
  /// [presidentMemberName] é o associado que o presidente representa — o
  /// vínculo que o tira do ranking do ano.
  /// [secretaryLogin] é o WhatsApp do secretário, só com dígitos — login e
  /// senha inicial dele. A conta nasce **dentro da transação** do cadastro,
  /// junto com o clube: assim não existe conta sem clube nem clube sem
  /// secretário.
  ///
  /// A resposta diz **se o vínculo do secretário foi criado**, e não apenas
  /// qual clube nasceu: é o banco que grava esse vínculo, e só ele sabe
  /// responder — ver `ClubRegistration`.
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
    required String presidentMemberName,
    required String secretaryMemberName,
    String? secretaryLogin,
  });

  /// Clube da sessão, resolvido pelo vínculo do usuário — nunca pelo slug da
  /// barra de endereço.
  Future<Result<Club>> currentClub();

  /// Clube pelo endereço público. Responde [NotFound] para slug inexistente
  /// **e** para clube bloqueado: o ranking sai do ar sem revelar nada.
  Future<Result<Club>> bySlug(String slug);

  /// Anos leonísticos com atividade lançada — os únicos que o filtro oferece.
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId);

  /// Idem, pelo endereço público.
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug);

  /// Estado de um ano: aberto, encerrado ou reaberto.
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year);

  /// Idem, pelo endereço público — a faixa de resultado oficial aparece para
  /// quem abre o link.
  Future<Result<YearStatus>> publicYearStatus(String slug, LionsYear year);

  /// Encerra o ano: o ranking vira resultado oficial e a escrita trava.
  Future<Result<void>> closeYear(String clubId, LionsYear year);
}

/// Contrato de administração dos acessos ao clube.
abstract interface class ClubAccessRepository {
  /// Quem tem acesso hoje — no máximo duas pessoas.
  Future<Result<List<ClubAccess>>> list(String clubId);

  /// Concede o acesso a uma conta, vinculada a um associado da lista.
  ///
  /// Registrar o mandato é consequência disto, e acontece no banco: é o que
  /// tira o associado do ranking do ano em andamento.
  Future<Result<void>> grant({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  });

  /// Troca a pessoa que ocupa o cargo, na virada da diretoria.
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  });

  /// Redefine a senha da outra pessoa do clube, sem acionar o administrador da
  /// plataforma.
  /// Devolve o acesso a quem perdeu a senha — ou perdeu a conta do Google.
  ///
  /// A senha volta a ser o **login da pessoa**, que é o WhatsApp dela, e a
  /// conta é remarcada como senha inicial: ela entra com o número e o sistema
  /// exige uma senha nova na hora. Devolve esse login, para a tela poder
  /// mostrar a mensagem pronta.
  ///
  /// Não há nada a comunicar além do que a pessoa já sabe — e é isso que
  /// permite ao clube resolver sozinho, "no mesmo dia", sem acionar o
  /// administrador da plataforma.
  Future<Result<String>> resetAccess(ClubRole role);
}
