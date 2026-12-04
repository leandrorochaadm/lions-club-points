import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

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

    /// Endereço legível e não-enumerável do ranking: `modelo-7k2m`.
    /// Imutável — o link divulgado nunca muda.
    required String slug,

    /// Preenchido quando o administrador da plataforma bloqueia o clube.
    DateTime? blockedAt,

    /// Horário do clube: conta todo prazo e todo horário (REQ-073). Calculado pelo banco.
    @Default(ClubTimeZone.saoPaulo) ClubTimeZone timeZone,
  }) = _Club;

  const Club._();

  /// Clube bloqueado: ninguém lança e o ranking sai do ar. Nenhum dado é
  /// apagado.
  bool get isBlocked => blockedAt != null;

  /// `Ji-Paraná` — o nome sem o prefixo institucional (`Lions Clube de`,
  /// `Lions Club`, `Lions`), para o cabeçalho.
  ///
  /// O prefixo é igual em todo clube: na tela de referência de 360 px ele só
  /// consome largura e empurra para as reticências justamente a parte que
  /// identifica o clube. Onde o nome sai do app — texto do WhatsApp, convite de
  /// acesso — use [name], que é o nome por extenso.
  ///
  /// Nome fora do padrão (ou que é só o prefixo) volta como veio: melhor um
  /// título longo que um título vazio.
  String get shortName {
    final short = name
        .replaceFirst(
          RegExp(
            r'^\s*lions(\s+clube?s?)?(\s+d[eao]s?)?\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceFirst(RegExp(r'^[\s\-–—:]+'), '')
        .trim();
    return short.isEmpty ? name.trim() : short;
  }
}
