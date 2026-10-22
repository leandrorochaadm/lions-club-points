import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';

/// Monta o ranking de um ano a partir das três leituras que ele exige.
///
/// **É caso de uso porque compõe** — o critério de guia de convenções: três leituras e
/// um construtor de entidade no fim. Enquanto isso morava no provider, a
/// composição estava em `presentation/`, e o provider precisava importar
/// `club_providers.dart` — a *presentation* de outra feature — para alcançar o
/// estado do ano. Aqui a dependência é `ClubRepository`, a interface de domínio
/// dela, que é o que a regra manda.
///
/// O que cada leitura traz, e por que nenhuma delas basta sozinha:
///
/// 1. **pontuações** — quem concorre e quanto somou, calculadas pelo
///    `ComputeScores` a partir das leituras cruas. Sem `compute` vale o
///    caminho legado (`RankingRepository.scores`), que existe só até o
///    passo 27;
/// 2. **estado do ano** — aberto, encerrado ou reaberto. É o que vira a faixa
///    de resultado oficial e o que trava a escrita;
/// 3. **anos com participação** — para saber se o ano escolhido teve algum
///    lançamento. Sem isso, um ano vazio apareceria como quarenta linhas
///    zeradas em vez do aviso; ver `Ranking.hasActivity`.
///
/// No caminho público (`bySlug`) com `snapshots`, o item 1 e o 2 vêm de
/// `public_year` e o item 3 de `public_club.years`: a cópia pronta publicada
/// pelo dirigente.
///
/// Com `ensurer`, `byClub` também garante a página pública do ano: lê o clube
/// da sessão e publica só se ainda não houver cópia (clubes migrados). Roda em
/// paralelo com a composição, e a falha dele nunca muda o ranking.
///
/// Ordem, posição e empate continuam em `Ranking.from` — este caso de uso
/// junta os dados, não decide o ranking.
///
/// **Uma falha em qualquer leitura falha tudo.** Não há ranking parcial: sem o
/// estado do ano não dá para dizer se o que está na tela é resultado oficial,
/// e mostrar a lista sem essa informação seria pior do que mostrar o erro.
class GetClubRanking {
  const GetClubRanking(
    this._ranking,
    this._club, {
    ComputeScores? compute,
    PublicSnapshotRepository? snapshots,
    PublicSnapshotEnsurer? ensurer,
  }) : _compute = compute,
       _snapshots = snapshots,
       _ensurer = ensurer;

  final RankingRepository _ranking;
  final ClubRepository _club;
  final ComputeScores? _compute;
  final PublicSnapshotRepository? _snapshots;
  final PublicSnapshotEnsurer? _ensurer;

  /// Ranking do clube da sessão.
  Future<Result<Ranking>> byClub(String clubId, LionsYear year) async {
    final ensured = PublicSnapshotRefresh.ensure(
      _ensurer,
      loadClub: _club.currentClub,
      clubId: clubId,
      year: year,
    );
    final ranking = await _compose(
      year: year,
      scores: () => _compute?.scores(clubId, year) ?? _ranking.scores(clubId, year),
      status: () => _club.yearStatus(clubId, year),
      years: () => _club.yearsWithActivity(clubId),
    );
    await ensured;
    return ranking;
  }

  /// Ranking pelo endereço público, sem login. Muda a origem das três
  /// leituras — o servidor decide o que responde a quem —, nunca a montagem.
  Future<Result<Ranking>> bySlug(String slug, LionsYear year) async {
    final snapshots = _snapshots;
    if (snapshots == null) {
      return _compose(
        year: year,
        scores: () => _ranking.publicScores(slug, year),
        status: () => _club.publicYearStatus(slug, year),
        years: () => _club.publicYearsWithActivity(slug),
      );
    }

    final PublicClubSnapshot club;
    switch (await snapshots.publicClub(slug)) {
      case Failed(:final failure):
        return Result<Ranking>.failure(failure);
      case Success(:final value):
        if (value == null) return const Result<Ranking>.failure(NotFound('este clube'));
        club = value;
    }

    final PublicYearSnapshot? snapshot;
    switch (await snapshots.publicYear(slug, year)) {
      case Failed(:final failure):
        return Result<Ranking>.failure(failure);
      case Success(:final value):
        snapshot = value;
    }

    return Result<Ranking>.success(
      Ranking.from(
        year: year,
        scores: snapshot?.scores ?? const <MemberScore>[],
        status: snapshot?.status ?? YearStatus.open(year),
        hasActivity: club.years.contains(year),
      ),
    );
  }

  Future<Result<Ranking>> _compose({
    required LionsYear year,
    required Future<Result<List<MemberScore>>> Function() scores,
    required Future<Result<YearStatus>> Function() status,
    required Future<Result<List<LionsYear>>> Function() years,
  }) async {
    final List<MemberScore> apurados;
    switch (await scores()) {
      case Failed(:final failure):
        return Result<Ranking>.failure(failure);
      case Success(:final value):
        apurados = value;
    }

    final YearStatus estado;
    switch (await status()) {
      case Failed(:final failure):
        return Result<Ranking>.failure(failure);
      case Success(:final value):
        estado = value;
    }

    final List<LionsYear> comAtividade;
    switch (await years()) {
      case Failed(:final failure):
        return Result<Ranking>.failure(failure);
      case Success(:final value):
        comAtividade = value;
    }

    return Result<Ranking>.success(
      Ranking.from(
        year: year,
        scores: apurados,
        status: estado,
        hasActivity: comAtividade.contains(year),
      ),
    );
  }
}
