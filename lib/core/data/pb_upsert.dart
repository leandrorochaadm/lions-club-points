import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:pocketbase/pocketbase.dart';

/// "Atualiza ou cria" por chave única.
abstract final class PbUpsert {
  /// Busca pelo [filter]; achou, faz `update`; não achou, faz `create`.
  ///
  /// Se o `create` voltar duplicado (outro dirigente criou o registro entre a
  /// busca e a gravação), busca de novo e faz `update`. Sem registro na segunda
  /// busca, relança o erro original.
  ///
  /// O corpo do `update` leva só [fields]: as [keys] ficam de fora porque a
  /// regra `KEEP_CLUB` do servidor recusa `club` no corpo de uma alteração.
  /// O `create` leva [keys], [fields] e, se houver, [createId].
  ///
  /// Qualquer outro erro é relançado como veio; quem chama roda isto dentro do
  /// `run` do datasource, que mapeia o erro uma vez só.
  static Future<RecordModel> save(
    RecordService service, {
    required String filter,
    required Map<String, dynamic> keys,
    required Map<String, dynamic> fields,
    String? createId,
  }) async {
    final existingId = await _findId(service, filter);
    if (existingId != null) return service.update(existingId, body: fields);

    try {
      return await service.create(
        body: {
          ...keys,
          ...fields,
          PbFields.id: ?createId,
        },
      );
    } on ClientException catch (error) {
      if (mapPocketBaseError(error) is! DuplicateException) rethrow;
      final racedId = await _findId(service, filter);
      if (racedId == null) rethrow;
      return service.update(racedId, body: fields);
    }
  }

  static Future<String?> _findId(RecordService service, String filter) async {
    final page = await service.getList(
      page: 1,
      perPage: 1,
      skipTotal: true,
      filter: filter,
      fields: PbFields.id,
    );
    return page.items.isEmpty ? null : page.items.first.id;
  }
}
