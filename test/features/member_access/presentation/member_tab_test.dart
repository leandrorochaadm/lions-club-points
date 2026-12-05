import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';

void main() {
  group('member tab', () {
    // REQ-088: the marked tab comes from the member address
    test('should map each member path to its tab', () {
      const cases = {
        '/associado': MemberTab.statement,
        '/associado/': MemberTab.statement,
        '/associado/ranking': MemberTab.ranking,
        '/associado/eventos': MemberTab.attendance,
        '/associado/eventos/a1/enquete': MemberTab.attendance,
        '/associado/presencas': MemberTab.attendance,
        '/associado/perfil': MemberTab.profile,
        '/associado/perfil/meu-acesso': MemberTab.profile,
        '/associado/desconhecido': MemberTab.statement,
      };

      for (final MapEntry(key: path, value: tab) in cases.entries) {
        expect(MemberTab.fromLocation(path), tab, reason: path);
      }
    });

    // REQ-088: each tab has a root address, in the order of the bar
    test('should give each tab its root location', () {
      expect(MemberTab.values, [MemberTab.ranking, MemberTab.attendance, MemberTab.statement, MemberTab.profile]);
      expect(MemberTab.ranking.location, '/associado/ranking');
      expect(MemberTab.attendance.location, '/associado/eventos');
      expect(MemberTab.statement.location, '/associado');
      expect(MemberTab.profile.location, '/associado/perfil');
    });
  });
}
