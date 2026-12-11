import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';

void main() {
  group('BoardTab', () {
    // REQ-105: the screens opened from a tab keep it marked
    for (final (path, tab) in [
      ('/clube', BoardTab.ranking),
      ('/clube/aprovacoes', BoardTab.pendingApprovals),
      ('/clube/eventos', BoardTab.activities),
      ('/clube/eventos/novo', BoardTab.activities),
      ('/clube/eventos/a1/editar', BoardTab.activities),
      ('/clube/eventos/a1/enquete', BoardTab.activities),
      ('/clube/associados', BoardTab.members),
      ('/clube/associados/m1', BoardTab.members),
      ('/clube/associados/m1/link-de-acesso', BoardTab.members),
      ('/clube/associados/colar', BoardTab.members),
      ('/clube/tabela-de-pontos', BoardTab.ranking),
      // REQ-106
      ('/clube/perfil', BoardTab.profile),
      ('/clube/tipos-evento', BoardTab.profile),
      ('/clube/acessos', BoardTab.profile),
      ('/clube/encerrar-ano', BoardTab.profile),
      ('/clube/desconhecido', BoardTab.ranking),
    ]) {
      test('should mark ${tab.name} on $path', () {
        expect(BoardTab.fromLocation(path), tab);
      });
    }

    // REQ-105: the 5 tabs, in this order: Aprovações, Eventos, Associados, Ranking and Perfil
    test('should declare the five tabs in order', () {
      expect(BoardTab.values, [
        BoardTab.pendingApprovals,
        BoardTab.activities,
        BoardTab.members,
        BoardTab.ranking,
        BoardTab.profile,
      ]);
    });

    test('should go to the root address of each tab', () {
      expect(BoardTab.pendingApprovals.location, Routes.pendingApprovals);
      expect(BoardTab.activities.location, Routes.activities);
      expect(BoardTab.members.location, Routes.members);
      expect(BoardTab.ranking.location, Routes.club);
      expect(BoardTab.profile.location, Routes.boardProfile);
    });

    test('should declare the profile tab as a root without back arrow', () {
      expect(Routes.boardProfile, '/clube/perfil');
      expect(Routes.all, contains(Routes.boardProfile));
      expect(Routes.parentOf(Routes.boardProfile), isNull);
    });
  });
}
