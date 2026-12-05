// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da lista de participações do ano (`ActivitiesPage`).
abstract final class ActivitiesKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('activities-club-async-view');

  /// `AsyncView` da lista de participações do ano.
  static const Key listAsyncView = Key('activities-list-async-view');

  /// Botão de nova participação, na barra superior.
  static const Key addButton = Key('activities-add-button');

  /// Ação de "nova participação" no estado vazio.
  static const Key emptyAddAction = Key('activities-empty-add-action');

  /// A lista de participações em si.
  static const Key list = Key('activities-list');

  /// Menu de ações (editar, cancelar) de uma participação.
  ///
  /// **Sem item de presença.** Ele apontava para uma tela própria de chamada, que
  /// deixou de existir: marcar presença é editar a participação, no mesmo
  /// formulário em que ela foi lançada.
  static Key menu(String activityId) => Key('activities-menu-$activityId');

  /// Item "editar" do menu de uma participação.
  static Key menuEdit(String activityId) => Key('activities-menu-edit-$activityId');

  /// Item "cancelar" do menu de uma participação.
  static Key menuCancel(String activityId) => Key('activities-menu-cancel-$activityId');

  /// Ficha da participação, aberta ao tocar na linha.
  static const Key detailsSheet = Key('activities-details-sheet');

  /// Observação **inteira** dentro da ficha — a da lista é cortada em 1 linha.
  static const Key detailsNote = Key('activities-details-note');

  /// Lista de presentes, por nome, dentro da ficha. A lista da tela mostra só a
  /// contagem — os nomes são uma leitura própria da ficha.
  static const Key detailsParticipants = Key('activities-details-participants');

  /// Um presente da lista da ficha.
  static Key detailsParticipant(String memberId) => Key('activities-details-participant-$memberId');

  /// Aviso de participação ainda sem chamada marcada. Ocupa o lugar da lista, e
  /// é a ausência dele que o teste afirma quando há presentes.
  static const Key detailsNoParticipants = Key('activities-details-no-participants');

  /// Botão de editar dentro da ficha.
  static const Key detailsEdit = Key('activities-details-edit');

  /// Botão de ver a enquete dentro da ficha. Só existe quando a participação tem enquete. REQ-067
  static const Key detailsPoll = Key('activities-details-poll');

  /// Botão de cancelar dentro da ficha. Só existe enquanto a participação vale —
  /// quem decide isso é o domínio (`canBeCanceled`), e é a ausência dele que o
  /// teste afirma para a participação já cancelada.
  static const Key detailsCancel = Key('activities-details-cancel');

  // O diálogo de confirmação de cancelamento (segundo toque) é o
  // `confirmAction` de `core/ui/widgets.dart` — widget compartilhado fora
  // desta fatia, sem `Key` própria. Os testes localizam seus botões por texto.
}

/// Chaves do formulário único de participação (`ActivityFormPage`).
///
/// Absorveu o que valia em `AttendanceKeys` e em `BonusEntryFormKeys`: as três
/// telas viraram uma, e três conjuntos de chaves para o mesmo campo eram três
/// formas de o mesmo teste discordar de si.
abstract final class ActivityFormKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('activity-form-club-async-view');

  /// `AsyncView` dos tipos oferecidos.
  static const Key typesAsyncView = Key('activity-form-types-async-view');

  /// `AsyncView` da participação sendo editada.
  static const Key activityAsyncView = Key('activity-form-activity-async-view');

  /// `AsyncView` dos associados ativos.
  static const Key membersAsyncView = Key('activity-form-members-async-view');

  /// Seletor do tipo de participação.
  static const Key typeField = Key('activity-form-type-field');

  /// Descrição do tipo escolhido, abaixo do dropdown. Some quando o tipo não tem
  /// descrição — e é a ausência que o teste precisa poder afirmar.
  static const Key typeDescription = Key('activity-form-type-description');

  /// Campo do nome da participação.
  static const Key nameField = Key('activity-form-name-field');

  /// Campo/gatilho de escolha da Data de início.
  static const Key startDateField = Key('activity-form-start-date-field');

  /// Campo/gatilho de escolha da Data de fim.
  static const Key endDateField = Key('activity-form-end-date-field');

  /// Switch that gives a new activity a poll.
  static const Key pollSwitch = Key('activity-form-poll-switch');

  /// Date of the poll deadline; only exists while the switch is on.
  static const Key pollDeadlineDateField = Key('activity-form-poll-deadline-date-field');

  /// Time of the poll deadline; only exists while the switch is on.
  static const Key pollDeadlineTimeField = Key('activity-form-poll-deadline-time-field');

  /// New poll deadline, asked when the dates of an activity with a poll change.
  static const Key pollRestartSection = Key('activity-form-poll-restart-section');

  /// Notice explaining why the dates are locked.
  static const Key datesLockedNotice = Key('activity-form-dates-locked-notice');

  /// Campo dos pontos da participação.
  static const Key pointsField = Key('activity-form-points-field');

  /// Seletor da causa global. Opcional: a primeira opção é "Nenhuma".
  static const Key causeField = Key('activity-form-cause-field');

  /// Campo da observação, multilinha e opcional.
  static const Key noteField = Key('activity-form-note-field');

  /// A lista de associados a marcar.
  static const Key participantsList = Key('activity-form-participants-list');

  /// Uma linha da lista de participantes.
  static Key participantTile(String memberId) => Key('activity-form-participant-$memberId');

  /// Row of a member whose attendance is not approved, in place of the checkbox.
  static Key participantDecision(String memberId) => Key('activity-form-participant-decision-$memberId');

  /// REQ-085: what the member answered in the poll for the day of the attendance, in the decision row.
  static Key participantPollHint(String attendanceId) => Key('activity-form-participant-poll-hint-$attendanceId');

  /// Status badge in the row of a member whose attendance is not approved.
  static Key participantStatus(String memberId) => Key('activity-form-participant-status-$memberId');

  static Key participantApprove(String attendanceId) => Key('activity-form-participant-approve-$attendanceId');

  static Key participantReject(String attendanceId) => Key('activity-form-participant-reject-$attendanceId');

  /// Contador '38 de 50 marcados'.
  static const Key participantsCounter = Key('activity-form-participants-counter');

  /// Botão "marcar todos".
  static const Key markAllButton = Key('activity-form-mark-all-button');

  /// Botão "desmarcar".
  static const Key unmarkAllButton = Key('activity-form-unmark-all-button');

  /// Botão de salvar.
  static const Key saveButton = Key('activity-form-save-button');
}

/// Chaves da tela de manutenção do catálogo de tipos (`ActivityTypesPage`).
///
/// Herdou as chaves de `CatalogPageKeys`, que morava em `core_keys.dart` porque a
/// tela era genérica e servia a dois catálogos. Com um catálogo, a tela deixou de
/// ser de `core/` e as chaves vieram com ela — os nomes mudaram de
/// `catalog-page-*` para `activity-types-*`.
abstract final class ActivityTypesKeys {
  /// A própria página, para escopar buscas do restante da tela.
  static const Key page = Key('activity-types-page');

  static const Key addButton = Key('activity-types-add');
  static const Key dialogName = Key('activity-types-dialog-name');
  static const Key dialogDescription = Key('activity-types-dialog-description');
  static const Key dialogPoints = Key('activity-types-dialog-points');
  static const Key dialogSave = Key('activity-types-dialog-save');
  static const Key dialogBack = Key('activity-types-dialog-back');

  /// Ficha do tipo, aberta ao tocar na linha.
  static const Key detailsSheet = Key('activity-types-details-sheet');

  /// Descrição **inteira** dentro da ficha — a da lista é cortada em 2 linhas.
  static const Key detailsDescription = Key('activity-types-details-description');

  /// Botão de editar dentro da ficha.
  static const Key detailsEdit = Key('activity-types-details-edit');

  /// Botão que ativa ou desativa, dentro da ficha. Um só, porque o estado decide
  /// qual das duas ações cabe.
  static const Key detailsToggle = Key('activity-types-details-toggle');

  /// Chip que mostra/esconde os tipos desativados. Só existe quando há algum.
  static const Key toggleArchived = Key('activity-types-toggle-archived');

  /// Aviso do teto alcançado, ao lado do botão desabilitado.
  static const Key limitNotice = Key('activity-types-limit-notice');

  /// Linha de um tipo.
  static Key row(String id) => Key('activity-types-row-$id');

  /// Menu de ações (editar/deixar de oferecer/voltar a oferecer) de um tipo.
  static Key rowMenu(String id) => Key('activity-types-row-menu-$id');

  /// Item "deixar de oferecer" — presente só quando o tipo é oferecido.
  static const Key menuArchive = Key('activity-types-menu-archive');

  /// Item "voltar a oferecer" — presente só quando o tipo está arquivado. Os
  /// dois são exclusivos, e é a ausência de cada um que o teste afirma.
  static const Key menuRestore = Key('activity-types-menu-restore');

  /// REQ-082: switch Conta na sequência inside the type sheet.
  static Key countsForStreakSwitch(String id) => Key('activity-types-counts-for-streak-$id');

  /// REQ-082: discreet mark on the row of a type that counts in the streak.
  static Key countsForStreakMark(String id) => Key('activity-types-counts-for-streak-mark-$id');
}
