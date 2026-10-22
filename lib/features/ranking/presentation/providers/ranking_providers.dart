import 'package:lions_club_points/core/data/legacy_unavailable.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/data/datasources/pocketbase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_share_text.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_member_statement.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ranking_providers.g.dart';

// O cliente é resolvido no primeiro pedido, porque montar o grafo não pode
// exigir o servidor.
@Riverpod(keepAlive: true)
RankingRemoteDataSource rankingRemoteDataSource(Ref ref) => PocketBaseRankingRemoteDataSource(
  () => ref.read(pocketBaseProvider),
  legacy: legacyUnavailable,
);

@Riverpod(keepAlive: true)
RankingRepository rankingRepository(Ref ref) => RankingRepositoryImpl(ref.watch(rankingRemoteDataSourceProvider));

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [RankingSourceRepository], senão `null`.
///
/// O teste de tipo é transição: um fake que só conhece o contrato antigo cai no
/// legado.
@Riverpod(keepAlive: true)
RankingSourceRepository? rankingSourceRepository(Ref ref) {
  final repository = ref.watch(rankingRepositoryProvider);
  if (repository is RankingSourceRepository) return repository as RankingSourceRepository;
  return null;
}

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [PublicSnapshotRepository], senão `null`.
///
/// O teste de tipo existe porque os contratos novo e antigo ainda são separados.
@Riverpod(keepAlive: true)
PublicSnapshotRepository? publicSnapshotRepository(Ref ref) {
  final repository = ref.watch(rankingRepositoryProvider);
  if (repository is PublicSnapshotRepository) return repository as PublicSnapshotRepository;
  return null;
}

@riverpod
ComputeScores? computeScores(Ref ref) {
  final sources = ref.watch(rankingSourceRepositoryProvider);
  if (sources == null) return null;
  final now = ref.watch(nowProvider);
  return ComputeScores(
    sources: sources,
    activities: ref.watch(activityRepositoryProvider),
    attendances: ref.watch(attendanceRepositoryProvider),
    now: () => now,
  );
}

@riverpod
GetPublicSnapshot getPublicSnapshot(Ref ref) =>
    GetPublicSnapshot(ref.watch(rankingRepositoryProvider), snapshots: ref.watch(publicSnapshotRepositoryProvider));

/// `null` quando não há snapshot ou cálculo (fakes antigos); quem publica
/// (passos 22–23) pula a publicação nesse caso.
@riverpod
PublishPublicSnapshot? publishPublicSnapshot(Ref ref) {
  final snapshots = ref.watch(publicSnapshotRepositoryProvider);
  final compute = ref.watch(computeScoresProvider);
  if (snapshots == null || compute == null) return null;
  return PublishPublicSnapshot(
    snapshots: snapshots,
    compute: compute,
    ranking: ref.watch(rankingRepositoryProvider),
    club: ref.watch(clubRepositoryProvider),
  );
}

@riverpod
GetMemberStatement getMemberStatement(Ref ref) =>
    GetMemberStatement(ref.watch(rankingRepositoryProvider), compute: ref.watch(computeScoresProvider));

@riverpod
BuildShareText buildShareText(Ref ref) => const BuildShareText();

@riverpod
GetClubRanking getClubRanking(Ref ref) => GetClubRanking(
  ref.watch(rankingRepositoryProvider),
  ref.watch(clubRepositoryProvider),
  compute: ref.watch(computeScoresProvider),
  snapshots: ref.watch(publicSnapshotRepositoryProvider),
  ensurer: ref.watch(publicSnapshotEnsurerProvider),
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
    ref.watch(getMemberStatementProvider)(memberId, year).unwrap();

/// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.
@riverpod
Future<Statement> publicMemberStatement(
  Ref ref,
  String slug,
  LionsYear year,
  String memberId,
) => ref.watch(getPublicSnapshotProvider).statement(slug: slug, year: year, memberId: memberId).unwrap();

@riverpod
Future<PointsTable> clubPointsTable(Ref ref, String clubId) =>
    ref.watch(rankingRepositoryProvider).pointsTable(clubId).unwrap();

@riverpod
Future<PointsTable> publicPointsTable(Ref ref, String slug) =>
    ref.watch(getPublicSnapshotProvider).pointsTable(slug).unwrap();
