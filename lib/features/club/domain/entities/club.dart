import 'package:freezed_annotation/freezed_annotation.dart';

part 'club.freezed.dart';

/// Clube de serviço cadastrado na plataforma.
///
/// Cada clube é um espaço isolado: nunca enxerga dados de outro. A garantia
/// disso é a RLS no banco, não este modelo.
@freezed
abstract class Club with _$Club {
  const factory Club({
    required String id,
    required String name,
    required String city,
    required String state,
    required String division,
    required String district,

    /// Só dígitos. A máscara é assunto da tela.
    required String cnpj,
    required String address,
    required String presidentName,
    required String presidentWhatsApp,
    required String secretaryName,
    required String secretaryWhatsApp,

    /// Endereço legível e não-enumerável do ranking: `lions-ji-parana-7k2m`.
    /// Imutável — o link divulgado nunca muda.
    required String slug,

    /// Preenchido quando o administrador da plataforma bloqueia o clube.
    DateTime? blockedAt,
  }) = _Club;

  const Club._();

  /// Clube bloqueado: ninguém lança e o ranking sai do ar. Nenhum dado é
  /// apagado.
  bool get isBlocked => blockedAt != null;
}
