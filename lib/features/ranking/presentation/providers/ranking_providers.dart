import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_share_text.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ranking_providers.g.dart';

@Riverpod(keepAlive: true)
RankingRemoteDataSource rankingRemoteDataSource(Ref ref) =>
    RankingRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
RankingRepository rankingRepository(Ref ref) =>
    RankingRepositoryImpl(ref.watch(rankingRemoteDataSourceProvider));

@riverpod
BuildShareText buildShareText(Ref ref) => const BuildShareText();

/// Ranking do clube logado.
///
/// O provider busca as pontuações, o estado do ano e a lista de anos com
/// atividade; **quem decide ordem, posição e o que fazer quando não há lista é
/// o domínio**, em `Ranking.from` e em `Ranking.blank`. Nenhuma dessas regras
/// aparece no widget.
///
/// **Atenção ao crescer daqui.** São três leituras e um construtor de entidade
/// no fim: pelo critério de guia de convenções isso já é composição, e um quarto dado
/// torna a extração de um `GetClubRanking` obrigatória, não opcional.
@riverpod
Future<Ranking> clubRanking(Ref ref, String clubId, LionsYear year) async {
  final scores = await ref
      .watch(rankingRepositoryProvider)
      .scores(clubId, year)
      .unwrap();
  final status = await ref.watch(yearStatusProvider(clubId, year).future);
  final years = await ref.watch(clubYearsProvider(clubId).future);
  return Ranking.from(
    year: year,
    scores: scores,
    status: status,
    hasActivity: years.contains(year),
  );
}

/// Ranking pelo endereço público, sem login.
@riverpod
Future<Ranking> publicRanking(Ref ref, String slug, LionsYear year) async {
  final scores = await ref
      .watch(rankingRepositoryProvider)
      .publicScores(slug, year)
      .unwrap();
  final status = await ref.watch(publicYearStatusProvider(slug, year).future);
  final years = await ref.watch(publicClubYearsProvider(slug).future);
  return Ranking.from(
    year: year,
    scores: scores,
    status: status,
    hasActivity: years.contains(year),
  );
}

/// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
/// Só com sessão.
@riverpod
Future<Statement> memberStatement(Ref ref, String memberId, LionsYear year) =>
    ref.watch(rankingRepositoryProvider).statement(memberId, year).unwrap();

/// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.
@riverpod
Future<Statement> publicMemberStatement(
  Ref ref,
  String slug,
  LionsYear year,
  String memberId,
) => ref
    .watch(rankingRepositoryProvider)
    .publicStatement(slug: slug, year: year, memberId: memberId)
    .unwrap();

@riverpod
Future<PointsTable> clubPointsTable(Ref ref, String clubId) =>
    ref.watch(rankingRepositoryProvider).pointsTable(clubId).unwrap();

@riverpod
Future<PointsTable> publicPointsTable(Ref ref, String slug) =>
    ref.watch(rankingRepositoryProvider).publicPointsTable(slug).unwrap();
