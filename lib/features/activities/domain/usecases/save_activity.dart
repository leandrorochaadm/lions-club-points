import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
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
  const ActivityDraft({
    required this.clubId,
    required this.activityTypeId,
    required this.name,
    required this.date,
    required this.points,
    required this.participantIds,
    this.id,
    this.note,
    this.globalCauseId,
  });

  /// Nulo cria; preenchido, altera. Uma tela, dois caminhos.
  final String? id;

  final String clubId;
  final String activityTypeId;
  final String name;
  final DateTime date;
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

    final saved = draft.id == null
        ? await _repository.create(
            clubId: draft.clubId,
            activityTypeId: draft.activityTypeId,
            name: draft.name.trim(),
            date: draft.date,
            points: draft.points,
            note: _cleaned(draft.note),
            globalCauseId: draft.globalCauseId,
          )
        : await _repository.update(
            id: draft.id!,
            activityTypeId: draft.activityTypeId,
            name: draft.name.trim(),
            date: draft.date,
            points: draft.points,
            note: _cleaned(draft.note),
            globalCauseId: draft.globalCauseId,
          );

    return switch (saved) {
      Failed(:final failure) => Result<String>.failure(failure),
      Success(:final value) => _saveAttendance(draft, value.id),
    };
  }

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
