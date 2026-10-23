import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:pocketbase/pocketbase.dart';

/// Monta a leitura pública por slug (`public_club` e `public_year`).
///
/// O slug vai na query porque a API Rule do passo 01 o exige. O superuser não
/// passa pelas regras e, sem o filtro, veria todos os clubes.
abstract final class PbPublicRead {
  /// Query com o slug, lida pela API Rule.
  static Map<String, dynamic> query(String slug) => {PbQueryParams.slug: slug};

  /// Restringe ao clube do slug e não bloqueado, só na sessão de superuser.
  ///
  /// Para anônimo e dirigente é `null`: o filtro por relação esbarraria na
  /// regra de `club`, que o anônimo não lê.
  static String? superuserFilter(PocketBase pb, String slug) {
    final store = pb.authStore;
    if (!store.isValid || store.record?.collectionName != PbCollections.superusers) return null;
    return pb.filter(
      '${PbFields.club}.${PbFields.slug} = {:slug} && ${PbFields.club}.${PbFields.blockedAt} = ""',
      {'slug': slug},
    );
  }

  /// Junta o filtro de superuser e o [extra] (já montado por `pb.filter`).
  /// Sem nenhum dos dois, devolve `null`.
  static String? filter(PocketBase pb, String slug, [String? extra]) {
    final parts = [
      if (extra != null && extra.isNotEmpty) extra,
      ?superuserFilter(pb, slug),
    ];
    return parts.isEmpty ? null : parts.join(' && ');
  }
}
