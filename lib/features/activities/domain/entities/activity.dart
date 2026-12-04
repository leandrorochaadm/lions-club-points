import 'package:equatable/equatable.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

/// Reunião, evento ou ação do clube que gera pontos para quem participa.
///
/// **É o lançamento único.** O antigo *lançamento avulso* era uma participação de
/// um só associado, guardada em outra tabela porque tinha observação e não tinha
/// lista de presença. Hoje a observação é daqui, e a lista de presença pode ter um
/// nome só — que é o caso do avulso, sem tabela própria para ele.
class Activity extends Equatable {
  /// Throws [ArgumentError] when neither [startDate] nor the legacy [date] is given.
  /// Without [endDate], the activity lasts a single day.
  Activity({
    required this.id,
    required this.clubId,
    required this.activityTypeId,
    required this.typeName,
    required this.name,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? date,
    required this.points,
    this.canceledAt,
    this.note,
    this.globalCauseId,
    this.globalCauseName,
    this.attendanceCount = 0,
  }) : startDate = startDate ?? date ?? (throw ArgumentError('startDate is required')),
       endDate = endDate ?? startDate ?? date ?? (throw ArgumentError('startDate is required'));

  final String id;
  final String clubId;
  final String activityTypeId;
  final String typeName;
  final String name;

  /// First day of the activity. It may be in the past: activities are recorded
  /// from the meeting minutes.
  final DateTime startDate;

  /// Last day of the activity. Equal to [startDate] for a single-day activity.
  final DateTime endDate;

  /// Valor da participação, copiado do tipo no lançamento — **não digitado**.
  /// Quem define os pontos é o tipo de participação; ver [pointsFromType].
  /// Alterar o valor padrão do tipo **não** reescreve o que já foi lançado.
  final int points;
  final DateTime? canceledAt;

  /// Observação: o que aconteceu, onde, com que impacto.
  ///
  /// É o que transforma uma linha de pontos em prestação de contas no extrato.
  /// Era campo obrigatório do lançamento avulso e opcional em nada; hoje é
  /// opcional e vale para qualquer participação — **de todos** os presentes,
  /// não de um, porque é a participação que é descrita, não a pessoa.
  final String? note;

  /// Causa global do Lions a que a participação se aplica, quando se aplica.
  ///
  /// Nula na maioria: reunião ordinária não serve causa nenhuma.
  final String? globalCauseId;

  /// Nome da causa, já resolvido pela consulta.
  ///
  /// Vem junto para o extrato e a lista não precisarem de uma segunda leitura
  /// por linha. A tela **não** decide o rótulo a partir do id.
  final String? globalCauseName;

  /// Quantos associados tiveram presença marcada. Usado no aviso de
  /// cancelamento e na lista de participações.
  final int attendanceCount;

  /// Legacy alias of [startDate], kept only for older tests.
  DateTime get date => startDate;

  /// Every day of the activity, without time of day. Empty for an invalid range.
  // REQ-051
  List<DateTime> get days {
    final lastDay = _dayOf(endDate);
    final days = <DateTime>[];
    // Built from calendar fields, not by adding a Duration, so no day is skipped or repeated.
    for (var offset = 0; ; offset++) {
      final day = DateTime(startDate.year, startDate.month, startDate.day + offset);
      if (day.isAfter(lastDay)) break;
      days.add(day);
    }
    return List.unmodifiable(days);
  }

  /// Whether [endDate] is on the same day as [startDate] or later.
  // REQ-051
  static bool isValidDateRange(DateTime startDate, DateTime endDate) => !_dayOf(endDate).isBefore(_dayOf(startDate));

  /// Whether this activity takes any day from [startDate] to [endDate], both included.
  /// False for an invalid range.
  // REQ-056
  bool sharesDayWith(DateTime startDate, DateTime endDate) =>
      isValidDateRange(startDate, endDate) &&
      !_dayOf(this.startDate).isAfter(_dayOf(endDate)) &&
      !_dayOf(startDate).isAfter(_dayOf(this.endDate));

  /// Whether the member may already mark their own attendance of [day]. [today] is the
  /// day on the club clock. The time of both is ignored.
  // REQ-019
  bool isSelfCheckInOpenOn(DateTime day, DateTime today) => !_dayOf(day).isAfter(_dayOf(today));

  /// Days after [endDate] in which the member may still mark their own attendance.
  // REQ-020
  static const int selfCheckInWindowDays = 30;

  /// Last day, without time of day, on which the member may mark their own attendance; open until it ends.
  /// Only binds the member: the board may still register attendances afterwards (REQ-043).
  // REQ-043: only the member's own marking; the board registers attendances after it.
  // REQ-020: built from calendar fields, not by adding a Duration
  DateTime get selfCheckInDeadline => DateTime(endDate.year, endDate.month, endDate.day + selfCheckInWindowDays);

  /// Whether [selfCheckInDeadline] is over on [today], the day on the club clock. The time is ignored.
  // REQ-020
  bool isSelfCheckInDeadlinePassedOn(DateTime today) => _dayOf(today).isAfter(selfCheckInDeadline);

  /// Whether the dates may still be changed: any attendance locks them.
  // REQ-075
  bool get canChangeDates => attendanceCount == 0;

  /// Whether [startDate] and [endDate] are the same days of this activity, ignoring the time of day.
  // REQ-075
  bool isSameDateRange(DateTime startDate, DateTime endDate) =>
      _dayOf(startDate) == _dayOf(this.startDate) && _dayOf(endDate) == _dayOf(this.endDate);

  static DateTime _dayOf(DateTime date) => DateTime(date.year, date.month, date.day);

  /// Quanto vale uma participação do [type] — o valor que a tela mostra e grava.
  ///
  /// Os pontos **não** são digitados: saem do tipo de participação. Um único
  /// caso escapa disso, e é o que este método guarda: numa edição em que o tipo
  /// **não** mudou, vale o que já foi lançado ([current]), porque mudar depois o
  /// valor padrão do tipo não reescreve o passado. Trocar o tipo na edição é
  /// outra coisa — aí a participação é de outro tipo, e passa a valer o dele.
  static int pointsFromType(ActivityType type, {Activity? current}) =>
      current != null && current.activityTypeId == type.id ? current.points : type.defaultPoints;

  /// Ano leonístico ao qual a participação pertence — **derivado da data de
  /// início**, nunca escolhido por quem lança.
  // REQ-051
  LionsYear get lionsYear => LionsYear.fromDate(startDate);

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

  /// A null argument keeps the current value, so this cannot clear a nullable field.
  Activity copyWith({
    String? id,
    String? clubId,
    String? activityTypeId,
    String? typeName,
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    int? points,
    DateTime? canceledAt,
    String? note,
    String? globalCauseId,
    String? globalCauseName,
    int? attendanceCount,
  }) => Activity(
    id: id ?? this.id,
    clubId: clubId ?? this.clubId,
    activityTypeId: activityTypeId ?? this.activityTypeId,
    typeName: typeName ?? this.typeName,
    name: name ?? this.name,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    points: points ?? this.points,
    canceledAt: canceledAt ?? this.canceledAt,
    note: note ?? this.note,
    globalCauseId: globalCauseId ?? this.globalCauseId,
    globalCauseName: globalCauseName ?? this.globalCauseName,
    attendanceCount: attendanceCount ?? this.attendanceCount,
  );

  @override
  List<Object?> get props => [
    id,
    clubId,
    activityTypeId,
    typeName,
    name,
    startDate,
    endDate,
    points,
    canceledAt,
    note,
    globalCauseId,
    globalCauseName,
    attendanceCount,
  ];
}
