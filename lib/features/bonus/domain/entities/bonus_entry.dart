import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'bonus_entry.freezed.dart';

/// Lançamento avulso: pontos por contribuição que não é presença em atividade.
///
/// Soma pontos **e conta como participação** no critério de desempate — é
/// contribuição como qualquer outra.
@freezed
abstract class BonusEntry with _$BonusEntry {
  const factory BonusEntry({
    required String id,
    required String clubId,
    required String bonusReasonId,
    required String reasonName,
    required String memberId,
    required String memberName,
    required DateTime date,

    /// Copiado do motivo no momento do lançamento e **não editável na tela**:
    /// alterar o valor padrão depois não reescreve o que já foi lançado.
    required int points,

    /// Observação obrigatória — é o que explica o lançamento no extrato e
    /// responde a contestação depois.
    required String note,
    String? createdByName,
    DateTime? createdAt,
  }) = _BonusEntry;

  const BonusEntry._();

  /// Derivado da data do lançamento, como em qualquer participação.
  LionsYear get lionsYear => LionsYear.fromDate(date);
}

/// Um lançamento avulso a ser criado, possivelmente para vários associados.
@freezed
abstract class BonusEntryDraft with _$BonusEntryDraft {
  const factory BonusEntryDraft({
    required String clubId,
    required String bonusReasonId,
    required DateTime date,
    required String note,

    /// Vários de uma vez: uma comissão de cinco pessoas vira cinco
    /// lançamentos, com a mesma observação.
    required List<String> memberIds,
  }) = _BonusEntryDraft;

  const BonusEntryDraft._();
}
