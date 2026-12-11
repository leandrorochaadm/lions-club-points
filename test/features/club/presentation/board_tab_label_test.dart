import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/board_tab_label.dart';

void main() {
  // REQ-105
  test('should label the tabs Aprovações, Eventos, Associados, Ranking and Perfil', () {
    expect(BoardTab.values.map((tab) => tab.label), ['Aprovações', 'Eventos', 'Associados', 'Ranking', 'Perfil']);
  });
}
