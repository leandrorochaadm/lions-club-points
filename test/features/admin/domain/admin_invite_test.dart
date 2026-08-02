import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';

/// O estado de um convite de fundação.
///
/// **Unitário de domínio: sem widget, sem `ProviderScope`, sem Supabase.** É a
/// prova de que a regra está na camada certa — se testá-la exigisse bombear um
/// widget, ela estaria na tela.
///
/// O relógio entra por parâmetro em todos os casos. Nenhum `DateTime.now()`
/// aqui: um teste que depende do relógio passa hoje e falha na virada do mês
/// sem ninguém ter mexido em nada.
void main() {
  final agora = DateTime(2026, 8, 2, 10);
  final ontem = DateTime(2026, 8);
  final amanha = DateTime(2026, 8, 3);

  AdminInvite convite({
    DateTime? expiresAt,
    DateTime? revokedAt,
    DateTime? claimedAt,
    String? clubId,
  }) => AdminInvite(
    code: 'LIONS-ABC234',
    expiresAt: expiresAt,
    revokedAt: revokedAt,
    claimedAt: claimedAt,
    clubId: clubId,
  );

  group('statusAt', () {
    test('emitido, no prazo e sem dono está aguardando', () {
      expect(
        convite(expiresAt: amanha).statusAt(agora),
        AdminInviteStatus.pending,
      );
    });

    test('sem prazo nenhum continua aguardando', () {
      // `expires_at` é anulável no esquema. Um convite sem prazo não vence —
      // tratá-lo como vencido tiraria de circulação um código que o banco
      // ainda aceita.
      expect(convite().statusAt(agora), AdminInviteStatus.pending);
    });

    test('passou do prazo sem ninguém aceitar está vencido', () {
      expect(
        convite(expiresAt: ontem).statusAt(agora),
        AdminInviteStatus.expired,
      );
    });

    test('o instante do vencimento já conta como vencido', () {
      // `!expiresAt.isAfter(now)`, e não `isBefore`: no segundo exato do
      // vencimento o banco já recusa o convite, e a tela precisa dizer o mesmo.
      expect(
        convite(expiresAt: agora).statusAt(agora),
        AdminInviteStatus.expired,
      );
    });

    test('aceito fora do prazo continua aceito, e não vencido', () {
      // **O caso que a ordem das verificações protege.** O prazo é para
      // aceitar; quem já aceitou não perde o direito de cadastrar o clube
      // porque o relógio passou. Marcá-lo como vencido faria o administrador
      // emitir um segundo convite para alguém que está no meio do cadastro.
      expect(
        convite(expiresAt: ontem, claimedAt: ontem).statusAt(agora),
        AdminInviteStatus.claimed,
      );
    });

    test('cancelado vence o aceite', () {
      // Um convite pode ter sido aceito e cancelado depois. O que importa
      // dizer é que ele está fora.
      expect(
        convite(claimedAt: ontem, revokedAt: agora).statusAt(agora),
        AdminInviteStatus.revoked,
      );
    });

    test('cancelado vence o vencimento', () {
      expect(
        convite(expiresAt: ontem, revokedAt: ontem).statusAt(agora),
        AdminInviteStatus.revoked,
      );
    });

    test('com clube carimbado fundou, mesmo com o prazo vencido', () {
      // O carimbo de `club_id` é o fim da linha do convite: o clube existe, e
      // nada do que aconteça com o prazo muda isso.
      expect(
        convite(expiresAt: ontem, claimedAt: ontem, clubId: 'c1').statusAt(agora),
        AdminInviteStatus.founded,
      );
    });
  });

  group('o que se pode fazer com ele', () {
    test('só o que está aguardando pode ser copiado e cancelado', () {
      expect(convite(expiresAt: amanha).canCopy(agora), isTrue);
      expect(convite(expiresAt: amanha).canRevoke(agora), isTrue);
    });

    test('vencido não se copia nem se cancela', () {
      // Copiar mandaria a alguém um código que já não funciona; cancelar seria
      // pedir ao banco algo que ele recusa.
      expect(convite(expiresAt: ontem).canCopy(agora), isFalse);
      expect(convite(expiresAt: ontem).canRevoke(agora), isFalse);
    });

    test('aceito não se cancela', () {
      // Cancelar aqui deixaria a pessoa com conta em pé, sem clube e sem
      // caminho de volta — e o banco recusa pelo mesmo motivo.
      expect(
        convite(expiresAt: amanha, claimedAt: ontem).canRevoke(agora),
        isFalse,
      );
    });

    test('cancelado não se cancela de novo', () {
      expect(convite(revokedAt: ontem).canRevoke(agora), isFalse);
    });
  });
}
