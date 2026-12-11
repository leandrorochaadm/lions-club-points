import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';

/// A jornada, do ponto de vista de **onde o usuário aterrissa**.
///
/// Não é teste de tela: é teste da decisão que escolhe o destino antes de
/// qualquer tela existir. Duas das regras são de segurança, e nenhuma delas
/// alguém confere à mão — ninguém digita `/clube/acessos` deslogado para ver o
/// que acontece.
String? go(
  String uri, {
  bool signedIn = false,
  bool mustChangePassword = false,
  bool isPlatformAdmin = false,
}) => redirectFor(
  requested: Uri.parse(uri),
  signedIn: signedIn,
  mustChangePassword: mustChangePassword,
  isPlatformAdmin: isPlatformAdmin,
);

void main() {
  group('visitante sem sessão', () {
    test('o link do WhatsApp abre sem login, em qualquer profundidade', () {
      // O trecho público inteiro: é o que circula no grupo do clube. Se
      // qualquer um destes desviasse para a entrada, o link estaria quebrado
      // para todo o clube de uma vez.
      expect(go('/c/modelo-7k2m'), isNull);
      expect(go('/c/modelo-7k2m/2026-2027'), isNull);
      expect(go('/c/modelo-7k2m/2026-2027/pontos'), isNull);
      expect(go('/c/modelo-7k2m/2026-2027/associado/m1'), isNull);
    });

    test('a entrada e o aceite do convite também abrem', () {
      // O convite **tem** de abrir sem sessão: quem recebe o link ainda não
      // tem conta, e é ali que ela nasce.
      expect(go(Routes.home), isNull);
      expect(go(Routes.invite), isNull);
      expect(go('${Routes.invite}?convite=LIONS-7K2MPX'), isNull);
    });

    // REQ-005: a visitor without a session opens the membership request screen
    test('o pedido de cadastro abre sem sessão', () {
      expect(go(Routes.membershipRequest), isNull);
    });

    test('o cadastro do clube **não** abre mais sem sessão', () {
      // Enquanto era público, qualquer pessoa na internet cadastrava um clube.
      // Agora só chega lá quem já entrou pelo convite — e o destino é guardado
      // para ser retomado.
      final desvio = go(Routes.registerClub);

      expect(desvio, startsWith(Routes.home));
      expect(desvio, contains(Uri.encodeComponent(Routes.registerClub)));
    });

    test('rota logada não abre, e o destino é guardado', () {
      // Guardar o destino é o que evita mandar a pessoa para o ranking depois
      // de ela ter pedido a tela de presença — ela teria de navegar de novo.
      final desvio = go(Routes.editActivity.replaceAll(':id', 'a1'));

      expect(desvio, startsWith(Routes.home));
      expect(
        Uri.parse(desvio!).queryParameters['destino'],
        '/clube/eventos/a1/editar',
      );
    });

    test('o destino guardado preserva a consulta do endereço', () {
      // O ano vai na consulta. Perdê-lo levaria a pessoa ao ano em andamento
      // depois de ela ter pedido um ano encerrado.
      final desvio = go('/clube/associados/m1?ano=2025-2026');

      expect(
        Uri.parse(desvio!).queryParameters['destino'],
        '/clube/associados/m1?ano=2025-2026',
      );
    });

    test('a área do administrador da plataforma não é exceção', () {
      expect(go(Routes.admin), startsWith(Routes.home));
    });

    test('a tela de troca de senha não abre sem sessão', () {
      // Não há senha a trocar sem conta. Deixá-la abrir seria uma tela morta
      // alcançável pela barra de endereço.
      //
      // Quem barra é a **primeira** regra, não a de "ninguém fica preso": sem
      // sessão, `/nova-senha` é rota logada como qualquer outra, e o destino é
      // guardado junto. Inofensivo — depois de entrar, a própria regra da senha
      // inicial decide se a tela ainda é necessária.
      final desvio = go(Routes.newPassword);

      expect(desvio, startsWith(Routes.home));
      expect(Uri.parse(desvio!).queryParameters['destino'], Routes.newPassword);
    });
  });

  group('sessão aberta', () {
    // REQ-001: the board lands on the pending approvals.
    test('quem já entrou não fica na tela de entrada', () {
      expect(go(Routes.home, signedIn: true), Routes.pendingApprovals);
    });

    test('o destino guardado é retomado depois de entrar', () {
      // Fecha o ciclo do caso 'rota logada não abre': a pessoa pediu presença,
      // entrou, e volta exatamente para a presença.
      final destino = Uri.encodeComponent('/clube/eventos/a1/editar');

      expect(
        go('${Routes.home}?destino=$destino', signedIn: true),
        '/clube/eventos/a1/editar',
      );
    });

    test('as telas do clube seguem sem desvio', () {
      expect(go(Routes.club, signedIn: true), isNull);
      expect(go(Routes.activities, signedIn: true), isNull);
      expect(go(Routes.accesses, signedIn: true), isNull);
      expect(go(Routes.closeYear, signedIn: true), isNull);
    });

    test('o ranking público continua acessível a quem está logado', () {
      // O secretário abre o próprio link para conferir o que o clube vê.
      expect(go('/c/modelo-7k2m/2026-2027', signedIn: true), isNull);
    });

    test('ninguém fica preso na tela de troca de senha', () {
      // Senha já trocada: a tela perdeu a razão de existir, e insistir nela
      // deixaria a pessoa sem saída.
      expect(go(Routes.newPassword, signedIn: true), Routes.pendingApprovals);
    });

    // REQ-001: the initial password changed, the board goes to its first screen.
    test('should send the board to pending approvals after changing the initial password', () {
      expect(go(Routes.newPassword, signedIn: true), Routes.pendingApprovals);
    });
  });

  group('senha inicial ainda não trocada', () {
    // A senha inicial é o WhatsApp da pessoa — número que meio clube conhece.
    // Enquanto ela valer, nada do clube é alcançável: é o que impede a senha
    // fraca de virar permanente.
    String? bloqueado(String uri) => go(uri, signedIn: true, mustChangePassword: true);

    test('nenhuma tela do clube é alcançável', () {
      expect(bloqueado(Routes.club), Routes.newPassword);
      expect(bloqueado(Routes.members), Routes.newPassword);
      expect(bloqueado(Routes.activities), Routes.newPassword);
      expect(bloqueado(Routes.accesses), Routes.newPassword);
      expect(bloqueado(Routes.newActivity), Routes.newPassword);
    });

    test('nem a entrada, nem a administração', () {
      // Voltar para a entrada seria a fuga óbvia: de lá, o desvio de "já
      // entrou" mandaria a pessoa para `/clube` e a trava não valeria nada.
      expect(bloqueado(Routes.home), Routes.newPassword);
      expect(bloqueado(Routes.admin), Routes.newPassword);
    });

    test('o cadastro do clube fica de fora, e precisa ficar', () {
      // A conta do presidente nasce com a senha inicial marcada, e nasce **no
      // meio** do cadastro. Sem esta exceção o formulário seria trocado pela
      // tela de senha antes de o clube existir — a tela sumindo no meio do
      // envio, de novo. A troca acontece logo depois, ao sair para `/clube`.
      expect(bloqueado(Routes.registerClub), isNull);
    });

    test('a própria tela de troca abre, senão não haveria como sair', () {
      expect(bloqueado(Routes.newPassword), isNull);
    });

    test('o ranking público continua aberto', () {
      // A exceção deliberada: o ranking não depende de sessão, e quem só quer
      // ver a pontuação não deve esbarrar na troca de senha de outra pessoa.
      expect(bloqueado('/c/modelo-7k2m'), isNull);
      expect(bloqueado('/c/modelo-7k2m/2026-2027'), isNull);
      expect(bloqueado('/c/modelo-7k2m/2026-2027/pontos'), isNull);
    });
  });

  group('o desvio nunca desvia para si mesmo', () {
    // Um destino que volta a ser desviado é laço infinito, e o `go_router`
    // aborta a navegação com a tela em branco. Aplicar a decisão ao resultado
    // dela é o que prova que não acontece.
    void naoRepete(String uri, {bool signedIn = false, bool trocar = false}) {
      final primeiro = go(uri, signedIn: signedIn, mustChangePassword: trocar);
      if (primeiro == null) return;
      final segundo = go(
        primeiro,
        signedIn: signedIn,
        mustChangePassword: trocar,
      );
      expect(
        segundo,
        anyOf(isNull, equals(primeiro)),
        reason: '$uri desviou para $primeiro, que desviou de novo para $segundo',
      );
    }

    test('deslogado', () {
      for (final uri in [
        Routes.home,
        Routes.club,
        Routes.newPassword,
        Routes.admin,
        '/clube/eventos/a1/editar',
      ]) {
        naoRepete(uri);
      }
    });

    test('logado', () {
      for (final uri in [Routes.home, Routes.club, Routes.newPassword]) {
        naoRepete(uri, signedIn: true);
      }
    });

    test('com senha inicial pendente', () {
      for (final uri in [
        Routes.home,
        Routes.club,
        Routes.newPassword,
        Routes.admin,
      ]) {
        naoRepete(uri, signedIn: true, trocar: true);
      }
    });
  });

  group('platform admin', () {
    // The admin has no club: `/clube` would show the "no club" screen, and the
    // admin area is not linked from anywhere.
    test('lands on the admin area after sign-in', () {
      expect(go(Routes.home, signedIn: true, isPlatformAdmin: true), Routes.admin);
    });

    test('lands on the admin area after changing the initial password', () {
      expect(go(Routes.newPassword, signedIn: true, isPlatformAdmin: true), Routes.admin);
    });

    test('a saved destination still wins', () {
      final saved = '${Routes.home}?destino=${Uri.encodeComponent('/admin/clube/c1')}';
      expect(go(saved, signedIn: true, isPlatformAdmin: true), '/admin/clube/c1');
    });

    test('the admin area does not redirect again', () {
      expect(go(Routes.admin, signedIn: true, isPlatformAdmin: true), isNull);
    });
  });

  group('member', () {
    String? asMember(String uri, {bool signedIn = true, bool isPlatformAdmin = false}) => redirectFor(
      requested: Uri.parse(uri),
      signedIn: signedIn,
      mustChangePassword: false,
      isPlatformAdmin: isPlatformAdmin,
      isMember: true,
    );

    String saved(String destination) => '${Routes.home}?destino=${Uri.encodeComponent(destination)}';

    // REQ-001 C1: João, an approved member, signs in with (69) 99999-0001 and the right password and lands on the
    // activities to mark attendance
    test('member lands on the mark part after sign-in', () {
      expect(asMember(Routes.home), Routes.memberActivities);
    });

    // REQ-001 C2: the president signs in with (69) 99999-0002 and lands on the pending approvals
    test('officer still lands on the club', () {
      expect(go(Routes.home, signedIn: true), Routes.pendingApprovals);
    });

    // REQ-001 C2
    test('should land the board on pending approvals when signed in without destination', () {
      expect(go(signInLanding(null), signedIn: true), Routes.pendingApprovals);
    });

    // REQ-001: a member who arrived through a saved address goes back to it
    test('a saved destination still wins for a member', () {
      expect(asMember(saved('/c/ji-parana/2026-2027')), '/c/ji-parana/2026-2027');
    });

    // REQ-001 C3: João, approved, arrived by the poll link of the 20/12 dinner and signs in: the poll of the dinner
    // opens
    test('a saved poll link wins for a member', () {
      expect(asMember(saved('/associado/eventos/a1/enquete')), '/associado/eventos/a1/enquete');
    });

    // REQ-001: a saved destination forbidden to the member ends on the mark part, without a loop
    test('a club destination sends the member to the mark part without loop', () {
      final first = asMember(saved('/clube/acessos'));
      expect(first, '/clube/acessos');
      expect(asMember(first!), Routes.memberActivities);
      expect(asMember(Routes.memberActivities), isNull);
    });

    // REQ-001: a member cannot open the board or the platform admin areas
    test('member cannot open club or admin areas', () {
      for (final uri in [Routes.club, '/clube/acessos', Routes.admin, '/admin/clube/c1']) {
        expect(asMember(uri), Routes.memberActivities, reason: uri);
      }
    });

    // REQ-001: a member opens their own home screen
    test('member home does not redirect again', () {
      expect(asMember(Routes.memberHome), isNull);
    });

    // REQ-001: a board officer asking for the member home goes to the pending approvals
    test('officer opening member home goes to the club', () {
      expect(go(Routes.memberHome, signedIn: true), Routes.pendingApprovals);
    });

    // REQ-001: without a session the member home asks for sign-in
    test('member home needs a session', () {
      expect(go(Routes.memberHome), '/?destino=%2Fassociado');
    });

    // REQ-001: an account with both flags is treated as platform admin
    test('platform admin wins over the member flag', () {
      expect(asMember(Routes.home, isPlatformAdmin: true), Routes.admin);
      expect(asMember(Routes.admin, isPlatformAdmin: true), isNull);
    });

    // REQ-001: a member with the password already changed leaves the new password screen for the mark part
    test('member leaving new password goes to the mark part', () {
      expect(asMember(Routes.newPassword), Routes.memberActivities);
    });

    // REQ-001: without a session the mark part asks for sign-in
    test('the mark part needs a session', () {
      expect(go(Routes.memberActivities), '/?destino=%2Fassociado%2Feventos');
    });

    // REQ-001: a signed-in member still opens the public ranking link
    test('member still opens the public ranking', () {
      expect(asMember('/c/ji-parana/2026-2027'), isNull);
    });
  });

  group('link de acesso', () {
    // REQ-015: a visitor without a session opens the access link
    test('should open the access link without a session', () {
      expect(go('${Routes.accessLink}?link=abc'), isNull);
    });

    // REQ-015: a signed-in member or board officer stays on the access link while signing in
    test('should not redirect the access link when signed in', () {
      final uri = Uri.parse('${Routes.accessLink}?link=abc');

      expect(
        redirectFor(requested: uri, signedIn: true, mustChangePassword: false, isMember: true),
        isNull,
      );
      expect(go(uri.toString(), signedIn: true), isNull);
    });
  });
}
