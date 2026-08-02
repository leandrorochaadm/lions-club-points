import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';

/// Regra de domínio: sem widget, sem `ProviderScope`, sem Supabase. Se testar
/// isto exigisse bombear um widget, a regra estaria na camada errada.
void main() {
  group('FounderInvite', () {
    test('convite pendente autoriza o cadastro do clube', () {
      const invite = FounderInvite(pending: true);

      expect(invite.canRegisterClub, isTrue);
    });

    test('sem convite pendente, não cadastra clube', () {
      const invite = FounderInvite(pending: false);

      expect(invite.canRegisterClub, isFalse);
    });

    test('a ausência nomeada é o mesmo que não ter convite', () {
      // `none` é o que a tela usa enquanto a leitura não chegou, e enquanto
      // não sabe ela não pode afirmar que a pessoa pode fundar um clube.
      expect(FounderInvite.none.pending, isFalse);
      expect(FounderInvite.none.canRegisterClub, isFalse);
      expect(FounderInvite.none, const FounderInvite(pending: false));
    });
  });
}
