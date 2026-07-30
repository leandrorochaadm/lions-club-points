// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da tela de lista de atividades (`ActivitiesPage`).
abstract final class ActivitiesKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('activities-club-async-view');

  /// `AsyncView` da lista de atividades do ano.
  static const Key listAsyncView = Key('activities-list-async-view');

  /// Botão de nova atividade, na barra superior.
  static const Key addButton = Key('activities-add-button');

  /// Ação de "nova atividade" no estado vazio.
  static const Key emptyAddAction = Key('activities-empty-add-action');

  /// A lista de atividades em si.
  static const Key list = Key('activities-list');

  /// Menu de ações (presença, editar, cancelar) de uma atividade.
  static Key menu(String activityId) => Key('activities-menu-$activityId');

  /// Item "marcar presença" do menu de uma atividade.
  static Key menuAttendance(String activityId) =>
      Key('activities-menu-attendance-$activityId');

  /// Item "editar" do menu de uma atividade.
  static Key menuEdit(String activityId) =>
      Key('activities-menu-edit-$activityId');

  /// Item "cancelar" do menu de uma atividade.
  static Key menuCancel(String activityId) =>
      Key('activities-menu-cancel-$activityId');

  // O diálogo de confirmação de cancelamento (segundo toque) é o
  // `confirmAction` de `core/ui/widgets.dart` — widget compartilhado fora
  // desta fatia, sem `Key` própria. Os testes localizam seus botões por texto.
}

/// Chaves do cadastro e edição de atividade (`ActivityFormPage`).
abstract final class ActivityFormKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('activity-form-club-async-view');

  /// `AsyncView` dos tipos oferecidos.
  static const Key typesAsyncView = Key('activity-form-types-async-view');

  /// `AsyncView` da atividade sendo editada.
  static const Key activityAsyncView = Key('activity-form-activity-async-view');

  /// Seletor do tipo de atividade.
  static const Key typeField = Key('activity-form-type-field');

  /// Campo do nome da atividade.
  static const Key nameField = Key('activity-form-name-field');

  /// Campo/gatilho de escolha da data.
  static const Key dateField = Key('activity-form-date-field');

  /// Campo dos pontos da atividade.
  static const Key pointsField = Key('activity-form-points-field');

  /// Botão de salvar.
  static const Key saveButton = Key('activity-form-save-button');
}

/// Chaves da tela de manutenção de tipos de atividade (`ActivityTypesPage`).
abstract final class ActivityTypesKeys {
  /// A própria `CatalogPage`, para escopar buscas do restante da tela.
  static const Key page = Key('activity-types-page');
}

/// Chaves da tela de marcar presença (`AttendancePage`).
abstract final class AttendanceKeys {
  /// `AsyncView` da atividade.
  static const Key activityAsyncView = Key('attendance-activity-async-view');

  /// `AsyncView` dos associados ativos.
  static const Key membersAsyncView = Key('attendance-members-async-view');

  /// `AsyncView` de quem já está marcado como presente.
  static const Key attendanceAsyncView = Key(
    'attendance-attendance-async-view',
  );

  /// A lista de associados da chamada.
  static const Key list = Key('attendance-list');

  /// Uma linha da chamada, por associado.
  static Key row(String memberId) => Key('attendance-row-$memberId');

  /// A caixa de marcação em si — a linha inteira também é tocável.
  static Key checkbox(String memberId) => Key('attendance-checkbox-$memberId');

  /// Botão "marcar todos".
  static const Key markAllButton = Key('attendance-mark-all-button');

  /// Botão "desmarcar".
  static const Key unmarkAllButton = Key('attendance-unmark-all-button');
}
