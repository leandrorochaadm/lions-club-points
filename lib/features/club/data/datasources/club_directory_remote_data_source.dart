import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:pocketbase/pocketbase.dart';

/// Lê todos os registros de `club`.
///
/// Usado só pela ferramenta de publicação, com token de superusuário. Sem
/// filtro: quem limita é a API Rule (superusuário vê todos; dirigente, só o
/// seu).
class ClubDirectoryRemoteDataSource with RemoteDataSource {
  const ClubDirectoryRemoteDataSource(this._client);

  final PocketBase Function() _client;

  Future<List<ClubModel>> all() => run(
    () async => (await _client().collection(PbCollections.club).getFullList(sort: PbFields.name))
        .map(ClubModel.fromRecord)
        .toList(),
  );
}
