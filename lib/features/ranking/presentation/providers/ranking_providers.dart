import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_share_text.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ranking_providers.g.dart';

@Riverpod(keepAlive: true)
RankingRemoteDataSource rankingRemoteDataSource(Ref ref) => RankingRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
RankingRepository rankingRepository(Ref ref) => RankingRepositoryImpl(ref.watch(rankingRemoteDataSourceProvider));

@riverpod
BuildShareText buildShareText(Ref ref) => const BuildShareText();

@riverpod
GetClubRanking getClubRanking(Ref ref) => GetClubRanking(
  ref.watch(rankingRepositoryProvider),
  ref.watch(clubRepositoryProvider),
);

/// Ranking do clube logado.
///
/// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
/// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
/// regras aparece aqui nem no widget.
///
/// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
/// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
/// derruba a família inteira. O `close_year_page` invalida também o
/// `yearStatusProvider`, que outras telas leem por conta própria.
@riverpod
Future<Ranking> clubRanking(Ref ref, String clubId, LionsYear year) =>
    ref.watch(getClubRankingProvider).byClub(clubId, year).unwrap();

/// Ranking pelo endereço público, sem login.
@riverpod
Future<Ranking> publicRanking(Ref ref, String slug, LionsYear year) =>
    ref.watch(getClubRankingProvider).bySlug(slug, year).unwrap();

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
) => ref.watch(rankingRepositoryProvider).publicStatement(slug: slug, year: year, memberId: memberId).unwrap();

@riverpod
Future<PointsTable> clubPointsTable(Ref ref, String clubId) =>
    ref.watch(rankingRepositoryProvider).pointsTable(clubId).unwrap();

@riverpod
Future<PointsTable> publicPointsTable(Ref ref, String slug) =>
    ref.watch(rankingRepositoryProvider).publicPointsTable(slug).unwrap();
