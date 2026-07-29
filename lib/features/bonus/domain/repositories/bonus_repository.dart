import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';

/// Contrato dos motivos de lançamento avulso.
abstract interface class BonusReasonRepository {
  Future<Result<List<BonusReason>>> list(
    String clubId, {
    bool onlyOffered = true,
  });

  Future<Result<BonusReason>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  });

  Future<Result<BonusReason>> update({
    required String id,
    required String name,
    required int defaultPoints,
  });

  Future<Result<void>> archive(String id);
}

/// Contrato dos lançamentos avulsos.
abstract interface class BonusEntryRepository {
  /// Conferência do ano: o que foi dado, para quem, por qual motivo, com qual
  /// observação e por quem foi lançado.
  Future<Result<List<BonusEntry>>> listByYear(String clubId, LionsYear year);

  /// Cria os lançamentos do rascunho — um por associado escolhido, todos com o
  /// mesmo motivo, data e observação.
  ///
  /// O valor não vem do rascunho: é lido do motivo no momento do lançamento.
  Future<Result<void>> create(BonusEntryDraft draft);
}
