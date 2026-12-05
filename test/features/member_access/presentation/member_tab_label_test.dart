import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab_label.dart';

void main() {
  group('member tab label', () {
    // REQ-088: the tabs are called Ranking, Presença, Extrato and Perfil
    test('should label each tab', () {
      expect(MemberTab.values.map((tab) => tab.label), ['Ranking', 'Presença', 'Extrato', 'Perfil']);
    });
  });
}
