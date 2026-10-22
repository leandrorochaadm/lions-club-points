import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_access_model.dart';
import 'package:lions_club_points/features/club/data/models/term_model.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:pocketbase/pocketbase.dart';

/// Leituras cruas do ranking e tabela de pontos logada no PocketBase.
///
/// O servidor só devolve registros do clube de quem pede (API Rules do passo
/// 01). Elegibilidade, soma e extrato são do domain. As leituras públicas
/// ainda passam pelo Supabase até o passo 15.
class PocketBaseRankingRemoteDataSource with RemoteDataSource implements RankingRemoteDataSource {
  const PocketBaseRankingRemoteDataSource(this._client, {required RankingRemoteDataSource Function() legacy})
    : _legacy = legacy;

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;
  final RankingRemoteDataSource Function() _legacy;

  static const String _memberSort = '${PbFields.firstName},${PbFields.lastName}';
  static const String _memberExpand = PbFields.member;
  static const String _accessFields =
      '${PbFields.id},${PbFields.club},${PbFields.role},${PbFields.member},${PbFields.user},'
      '${PbExpand.prefix}.${PbFields.member}.${PbFields.firstName},'
      '${PbExpand.prefix}.${PbFields.member}.${PbFields.lastName}';
  static const String _termFields =
      '${PbFields.id},${PbFields.club},${PbFields.lionsYear},${PbFields.role},${PbFields.member}';
  static const String _pointsFields = '${PbFields.name},${PbFields.description},${PbFields.defaultPoints}';

  @override
  Future<List<MemberModel>> members(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.member)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}', {'club': clubId}),
          sort: _memberSort,
        );
    return records.map(MemberModel.fromRecord).toList();
  });

  @override
  Future<MemberModel> member(String memberId) => run(() async {
    final record = await _client().collection(PbCollections.member).getOne(memberId);
    return MemberModel.fromRecord(record);
  });

  @override
  Future<List<ClubAccessModel>> accesses(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.clubAccess)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}', {'club': clubId}),
          expand: _memberExpand,
          fields: _accessFields,
        );
    return records.map(ClubAccessModel.fromRecord).toList();
  });

  @override
  Future<List<TermModel>> terms(String clubId, int year) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.term)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year}', {
            'club': clubId,
            'year': year,
          }),
          fields: _termFields,
        );
    return records.map(TermModel.fromRecord).toList();
  });

  @override
  Future<List<PointsTableRowModel>> pointsTable(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.activityType)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.archivedAt} = ""', {'club': clubId}),
          fields: _pointsFields,
        );
    return records.map(PointsTableRowModel.fromRecord).toList();
  });

  @override
  Future<List<MemberScoreModel>> publicScores(String slug, int year) => _legacy().publicScores(slug, year);

  @override
  Future<List<StatementEntryModel>> publicStatement({
    required String slug,
    required int year,
    required String memberId,
  }) => _legacy().publicStatement(slug: slug, year: year, memberId: memberId);

  @override
  Future<MemberScoreModel?> publicStatementHeader({
    required String slug,
    required int year,
    required String memberId,
  }) => _legacy().publicStatementHeader(slug: slug, year: year, memberId: memberId);

  @override
  Future<List<PointsTableRowModel>> publicPointsTable(String slug) => _legacy().publicPointsTable(slug);

  @override
  Future<List<MemberScoreModel>> scores(String clubId, int year) => run(
    () async => throw UnsupportedError('Logged ranking is computed in the domain; removed in step 27'),
  );

  @override
  Future<List<StatementEntryModel>> statement(String memberId, int year) => run(
    () async => throw UnsupportedError('Logged ranking is computed in the domain; removed in step 27'),
  );

  @override
  Future<String> memberName(String memberId) => run(
    () async => throw UnsupportedError('Logged ranking is computed in the domain; removed in step 27'),
  );
}
