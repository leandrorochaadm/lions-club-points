import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// O que o formulário único envia num toque.
///
/// Ocupa o lugar do antigo `BonusEntryDraft`, e a diferença entre os dois é a
/// refatoração inteira em miniatura: o rascunho de avulso não tinha campo de
/// pontos (o valor vinha do motivo, sem discussão) e exigia observação e ao menos
/// um associado. Aqui os pontos são editáveis, a observação é opcional e a lista
/// de participantes pode vir vazia — porque este rascunho descreve **uma**
/// participação, e não N linhas de pontos.
class ActivityDraft {
  /// [date] is the legacy name of [startDate]. Without [endDate] the activity
  /// lasts a single day. Throws [ArgumentError] when no start date is given.
  ActivityDraft({
    required this.clubId,
    required this.activityTypeId,
    required this.name,
    required this.points,
    required this.participantIds,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? date,
    this.id,
    this.note,
    this.globalCauseId,
    this.original,
  }) : startDate = startDate ?? date ?? (throw ArgumentError.notNull('startDate')),
       endDate = endDate ?? startDate ?? date ?? (throw ArgumentError.notNull('startDate'));

  /// REQ-051: form field key of the end date.
  static const String endDateField = 'endDate';

  /// Nulo cria; preenchido, altera. Uma tela, dois caminhos.
  final String? id;

  final String clubId;
  final String activityTypeId;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int points;

  /// Quem participou. **Pode ser vazio, e isso é válido.**
  ///
  /// É o que preserva o fluxo de duas etapas que o clube já usava: lançar a
  /// reunião antes dela acontecer e marcar a presença durante. Exigir pelo menos
  /// um participante — como o avulso exigia — obrigaria o secretário a marcar
  /// alguém para poder salvar, e um nome marcado por engano vale pontos.
  final Set<String> participantIds;

  final String? note;
  final String? globalCauseId;

  /// The activity as it was when editing started; null for a new one.
  // REQ-075
  final Activity? original;

  /// Legacy name of [startDate], kept for old callers.
  DateTime get date => startDate;

  /// Whether this edit moves the activity to other days; never true for a new one.
  // REQ-059
  bool get changesDates {
    final original = this.original;
    return original != null && !original.isSameDateRange(startDate, endDate);
  }
}

/// Salva a participação e os participantes num envio só.
///
/// **Existe porque compõe.** O repositório continua com duas operações — gravar a
/// participação e substituir a marcação de presença —, e alguém precisa costurá-las
/// na ordem certa, parando na primeira falha. Sem este usecase essa composição
/// cairia no notifier, que é `presentation`, e o guia de convenções a proíbe ali.
///
/// A ordem não é escolha de estilo: a presença referencia a participação, e o id
/// dela só existe depois da primeira gravação. Num caminho de criação, marcar
/// antes é impossível.
class SaveActivity {
  const SaveActivity(this._repository);

  final ActivityRepository _repository;

  /// Devolve o id da participação salva — o formulário precisa dele para navegar
  /// para a edição depois de criar.
  Future<Result<String>> call(ActivityDraft draft) async {
    // Zero não é pontuação, é ausência dela — e um lançamento de zero ponto
    // engorda a contagem de participações sem somar nada, mudando o desempate do
    // ranking. A regra mora em `ActivityType`; aqui ela é aplicada.
    if (!ActivityType.isValidPoints(draft.points)) {
      return const Result<String>.failure(
        ValidationFailure(S.pointsMustBePositive, field: 'points'),
      );
    }

    // REQ-075: the dates of an activity with attendance are not changed.
    final original = draft.original;
    if (original != null && !original.canChangeDates && !original.isSameDateRange(draft.startDate, draft.endDate)) {
      return const Result<String>.failure(ValidationFailure(S.activityDatesLocked));
    }

    // REQ-051: an end date before the start date is not saved.
    if (!Activity.isValidDateRange(draft.startDate, draft.endDate)) {
      return const Result<String>.failure(
        ValidationFailure(S.activityEndBeforeStart, field: ActivityDraft.endDateField),
      );
    }

    final saved = await _save(draft);

    return switch (saved) {
      Failed(:final failure) => Result<String>.failure(failure),
      Success(:final value) => _saveAttendance(draft, value.id),
    };
  }

  Future<Result<Activity>> _save(ActivityDraft draft) {
    final repository = _repository;
    final id = draft.id;
    final name = draft.name.trim();
    final note = _cleaned(draft.note);

    // REQ-051: repositories without date range support save a single-day activity.
    if (repository is ActivityDateRangeWriter) {
      final writer = repository as ActivityDateRangeWriter;
      return id == null
          ? writer.createWithDateRange(
              clubId: draft.clubId,
              activityTypeId: draft.activityTypeId,
              name: name,
              startDate: draft.startDate,
              endDate: draft.endDate,
              points: draft.points,
              note: note,
              globalCauseId: draft.globalCauseId,
            )
          : writer.updateWithDateRange(
              id: id,
              activityTypeId: draft.activityTypeId,
              name: name,
              startDate: draft.startDate,
              endDate: draft.endDate,
              points: draft.points,
              note: note,
              globalCauseId: draft.globalCauseId,
            );
    }

    return id == null
        ? repository.create(
            clubId: draft.clubId,
            activityTypeId: draft.activityTypeId,
            name: name,
            date: draft.startDate,
            points: draft.points,
            note: note,
            globalCauseId: draft.globalCauseId,
          )
        : repository.update(
            id: id,
            activityTypeId: draft.activityTypeId,
            name: name,
            date: draft.startDate,
            points: draft.points,
            note: note,
            globalCauseId: draft.globalCauseId,
          );
  }

  // REQ-043: the board saves attendances of any activity, even after Activity.selfCheckInDeadline.
  Future<Result<String>> _saveAttendance(ActivityDraft draft, String id) async {
    final attendance = await _repository.saveAttendance(
      clubId: draft.clubId,
      activityId: id,
      presentMemberIds: draft.participantIds,
    );

    // A participação está gravada; só a marcação falhou. Devolver a falha é
    // correto — o secretário precisa saber que a presença não entrou —, e o id
    // não se perde: ele reenvia, e o `id` do rascunho agora existe, então o
    // segundo envio altera em vez de criar outra participação.
    return switch (attendance) {
      Failed(:final failure) => Result<String>.failure(failure),
      Success() => Result<String>.success(id),
    };
  }

  /// Observação em branco vira nula — ausência, não string vazia.
  static String? _cleaned(String? note) {
    final trimmed = note?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
