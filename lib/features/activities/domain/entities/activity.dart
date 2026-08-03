import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'activity.freezed.dart';

/// Reunião, evento ou ação do clube que gera pontos para quem participa.
///
/// **É o lançamento único.** O antigo *lançamento avulso* era uma participação de
/// um só associado, guardada em outra tabela porque tinha observação e não tinha
/// lista de presença. Hoje a observação é daqui, e a lista de presença pode ter um
/// nome só — que é o caso do avulso, sem tabela própria para ele.
@freezed
abstract class Activity with _$Activity {
  const factory Activity({
    required String id,
    required String clubId,
    required String activityTypeId,
    required String typeName,
    required String name,

    /// Data em que a participação aconteceu. Pode ser retroativa: as
    /// participações são lançadas a partir das atas.
    required DateTime date,

    /// Valor da participação, copiado do tipo no lançamento e editável aqui.
    /// Alterar o valor padrão do tipo **não** reescreve o que já foi lançado.
    required int points,
    DateTime? canceledAt,

    /// Observação: o que aconteceu, onde, com que impacto.
    ///
    /// É o que transforma uma linha de pontos em prestação de contas no extrato.
    /// Era campo obrigatório do lançamento avulso e opcional em nada; hoje é
    /// opcional e vale para qualquer participação — **de todos** os presentes,
    /// não de um, porque é a participação que é descrita, não a pessoa.
    String? note,

    /// Causa global do Lions a que a participação se aplica, quando se aplica.
    ///
    /// Nula na maioria: reunião ordinária não serve causa nenhuma.
    String? globalCauseId,

    /// Nome da causa, já resolvido pela consulta.
    ///
    /// Vem junto para o extrato e a lista não precisarem de uma segunda leitura
    /// por linha. A tela **não** decide o rótulo a partir do id.
    String? globalCauseName,

    /// Quantos associados tiveram presença marcada. Usado no aviso de
    /// cancelamento e na lista de participações.
    @Default(0) int attendanceCount,
  }) = _Activity;

  const Activity._();

  /// Ano leonístico ao qual a participação pertence — **derivado da data**,
  /// nunca escolhido por quem lança.
  LionsYear get lionsYear => LionsYear.fromDate(date);

  /// Participação cancelada continua no histórico, mas não conta para ninguém.
  bool get isCanceled => canceledAt != null;

  /// Só faz sentido cancelar o que ainda vale. A tela pergunta isto ao
  /// domínio em vez de decidir sozinha.
  bool get canBeCanceled => !isCanceled;

  /// Total de pontos que o cancelamento retira do clube — o número que a
  /// confirmação precisa mostrar antes do segundo toque.
  int get pointsAtStake => points * attendanceCount;

  /// `true` quando a participação se aplica a uma causa global do Lions.
  ///
  /// A tela pergunta isto em vez de comparar `globalCauseName` com nulo: o dado
  /// que decide é o id, e o nome é só a forma de exibi-lo.
  bool get hasGlobalCause => globalCauseId != null;
}
