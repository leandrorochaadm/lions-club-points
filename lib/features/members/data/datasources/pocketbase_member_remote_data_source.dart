import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/members/domain/member_names.dart';
import 'package:pocketbase/pocketbase.dart';

/// CRUD de `member` no PocketBase.
///
/// O servidor confere só o clube (dirigente, clube ativo e clube imutável no
/// update). Nome vazio e repetido são do domain.
class PocketBaseMemberRemoteDataSource with RemoteDataSource implements MemberRemoteDataSource {
  const PocketBaseMemberRemoteDataSource(this._client);

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;

  Future<List<MemberModel>> _fetch(String clubId) async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.member)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}', {'club': clubId}),
          sort: '${PbFields.firstName},${PbFields.lastName}',
        );
    return records.map(MemberModel.fromRecord).toList();
  }

  @override
  Future<List<MemberModel>> list(String clubId) => run(() => _fetch(clubId));

  @override
  Future<MemberModel> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) => run(() async {
    final record = await _client()
        .collection(PbCollections.member)
        .create(
          body: MemberModel.createBody(clubId: clubId, firstName: firstName, lastName: lastName),
        );
    return MemberModel.fromRecord(record);
  });

  /// Ignora os nomes já cadastrados e grava os novos em um batch: ou entram
  /// todos, ou nenhum.
  @override
  Future<List<MemberModel>> addMany({
    required String clubId,
    required List<MemberName> names,
  }) => run(() async {
    final existing = await _fetch(clubId);
    final fresh = MemberNames.notTaken(existing.map((model) => model.toEntity()), names);
    if (fresh.isEmpty) return const <MemberModel>[];

    final batch = _client().createBatch();
    for (final name in fresh) {
      batch
          .collection(PbCollections.member)
          .create(
            body: MemberModel.createBody(clubId: clubId, firstName: name.firstName, lastName: name.lastName),
          );
    }
    final results = await batch.send();
    return [
      for (final result in results)
        MemberModel.fromRecord(RecordModel.fromJson(Map<String, dynamic>.from(result.body as Map))),
    ];
  });

  @override
  Future<MemberModel> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) => run(() async {
    final record = await _client()
        .collection(PbCollections.member)
        .update(
          memberId,
          body: MemberModel.nameBody(firstName: firstName, lastName: lastName),
        );
    return MemberModel.fromRecord(record);
  });

  @override
  Future<void> setActive({required String memberId, required bool active}) => run(() async {
    await _client().collection(PbCollections.member).update(memberId, body: {PbFields.active: active});
  });
}
