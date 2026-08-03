import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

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

    /// Valor da participação, copiado do tipo no lançamento — **não digitado**.
    /// Quem define os pontos é o tipo de participação; ver [pointsFromType].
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

  /// Quanto vale uma participação do [type] — o valor que a tela mostra e grava.
  ///
  /// Os pontos **não** são digitados: saem do tipo de participação. Um único
  /// caso escapa disso, e é o que este método guarda: numa edição em que o tipo
  /// **não** mudou, vale o que já foi lançado ([current]), porque mudar depois o
  /// valor padrão do tipo não reescreve o passado. Trocar o tipo na edição é
  /// outra coisa — aí a participação é de outro tipo, e passa a valer o dele.
  static int pointsFromType(ActivityType type, {Activity? current}) =>
      current != null && current.activityTypeId == type.id ? current.points : type.defaultPoints;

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
