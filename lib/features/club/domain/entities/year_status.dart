import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'year_status.freezed.dart';

/// Estado de um ano leonístico num clube: aberto ou encerrado.
///
/// Encerrar torna o ranking resultado oficial e trava a escrita — ninguém
/// altera a premiação depois de entregue. Só o administrador da plataforma
/// reabre, e a reabertura nunca some da tela.
@freezed
abstract class YearStatus with _$YearStatus {
  const factory YearStatus({
    required LionsYear year,
    DateTime? closedAt,
    DateTime? reopenedAt,
  }) = _YearStatus;

  const YearStatus._();

  /// Ano ainda não encerrado — o caso de um ano sem registro nenhum.
  factory YearStatus.open(LionsYear year) => YearStatus(year: year);

  /// `true` enquanto o ano estiver encerrado.
  ///
  /// Uma reabertura posterior ao encerramento volta a liberar a escrita: o que
  /// vale é qual dos dois aconteceu por último.
  bool get isClosed {
    if (closedAt == null) return false;
    if (reopenedAt == null) return true;
    return reopenedAt!.isBefore(closedAt!);
  }

  /// `true` quando o ano foi reaberto depois de encerrado. A informação
  /// aparece na faixa do ranking, não só no histórico.
  bool get wasReopened => reopenedAt != null;

  /// Impede escrita neste ano? É a pergunta que a tela faz ao domínio antes de
  /// habilitar um botão de salvar.
  bool get blocksWriting => isClosed;
}
