import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'activity.freezed.dart';

/// Reunião, evento ou ação do clube que gera pontos para quem participa.
@freezed
abstract class Activity with _$Activity {
  const factory Activity({
    required String id,
    required String clubId,
    required String activityTypeId,
    required String typeName,
    required String name,

    /// Data em que a atividade aconteceu. Pode ser retroativa: as atividades
    /// são lançadas a partir das atas.
    required DateTime date,

    /// Valor da atividade, copiado do tipo no cadastro e editável aqui.
    /// Alterar o valor padrão do tipo **não** reescreve o que já foi lançado.
    required int points,
    DateTime? canceledAt,

    /// Quantos associados tiveram presença marcada. Usado no aviso de
    /// cancelamento e na lista de atividades.
    @Default(0) int attendanceCount,
  }) = _Activity;

  const Activity._();

  /// Ano leonístico ao qual a atividade pertence — **derivado da data**, nunca
  /// escolhido por quem lança.
  LionsYear get lionsYear => LionsYear.fromDate(date);

  /// Atividade cancelada continua no histórico, mas não conta para ninguém.
  bool get isCanceled => canceledAt != null;

  /// Só faz sentido cancelar o que ainda vale. A tela pergunta isto ao
  /// domínio em vez de decidir sozinha.
  bool get canBeCanceled => !isCanceled;

  /// Total de pontos que o cancelamento retira do clube — o número que a
  /// confirmação precisa mostrar antes do segundo toque.
  int get pointsAtStake => points * attendanceCount;
}
