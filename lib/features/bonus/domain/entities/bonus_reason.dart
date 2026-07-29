import 'package:freezed_annotation/freezed_annotation.dart';

part 'bonus_reason.freezed.dart';

/// Motivo de lançamento avulso, criado pelo clube, com valor padrão.
///
/// Espelha o tipo de atividade: existe para que a pontuação por mérito siga
/// **uma regra do clube**, e não a decisão de quem lança.
@freezed
abstract class BonusReason with _$BonusReason {
  const factory BonusReason({
    required String id,
    required String clubId,
    required String name,
    required int defaultPoints,

    /// Motivo arquivado deixa de ser oferecido, sem alterar os lançamentos
    /// passados.
    DateTime? archivedAt,
  }) = _BonusReason;

  const BonusReason._();

  bool get isOffered => archivedAt == null;
}
