import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';

void main() {
  // The screens say "evento", not "participação"
  test('should name activities as eventos', () {
    expect(S.appDescription, 'Ranking de eventos dos associados do clube.');
    expect(S.participations(1), '1 evento');
    expect(S.participations(2), '2 eventos');
    expect(S.aheadByParticipations, 'Você está na frente pelo número de eventos');
    expect(S.yearWithoutActivity('2026-2027'), 'Não há eventos no ano 2026-2027.');
    expect(S.availableYears, 'Anos com evento lançado:');
    expect(S.noYearWithActivity, 'Este clube ainda não lançou nenhum evento.');
    expect(S.statementEmptyHint, 'Os eventos aparecem aqui assim que forem lançados.');
    expect(S.activitiesTitle, 'Eventos');
    expect(S.newActivity, 'Novo evento');
    expect(S.activitiesEmptyTitle, 'Nenhum evento neste ano');
    expect(S.saveActivity, 'Salvar evento');
    expect(S.activitySaved, 'Evento salvo.');
    expect(S.activityTypesTitle, 'Tipos de evento');
    expect(S.newActivityType, 'Novo tipo de evento');
    expect(S.activityTypesFootnote, 'Alterar o valor não muda os eventos já lançados.');
  });

  // REQ-105, REQ-106 and rule 16
  test('should name the board tabs, the profile and the new member button', () {
    expect(S.boardTabPendingApprovals, 'Aprovações');
    expect(S.boardTabActivities, 'Eventos');
    expect(S.boardTabMembers, 'Associados');
    expect(S.boardTabRanking, 'Ranking');
    expect(S.boardTabProfile, 'Perfil');
    expect(S.boardProfileTitle, 'Perfil');
    expect(S.moreOptions, 'Mais opções');
    expect(S.newMember, 'Novo associado');
  });
}
