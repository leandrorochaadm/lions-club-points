import 'package:lions_club_points/core/routing/app_routes.dart';

const _internalPrefix = '/';
const _externalPrefix = '//';

// REQ-061: after signing in, go back to the kept link.
/// Where to go once signed in: [destination] when it is a path of this app, otherwise [Routes.home], where
/// [redirectFor] picks the first screen of each account (REQ-001).
String signInLanding(String? destination) {
  final isInternal =
      destination != null && destination.startsWith(_internalPrefix) && !destination.startsWith(_externalPrefix);
  return isInternal ? destination : Routes.home;
}

/// Para onde o endereço pedido deve ser desviado — ou `null` para seguir.
///
/// **É decisão, não navegação.** Quem escolhe o destino é esta função; o
/// `go_router` só a executa. Duas das quatro regras aqui são de segurança, e
/// nenhuma delas é sobre aparência:
///
/// - rota logada sem sessão não abre, e o destino pedido é **guardado** para ser
///   retomado depois de entrar;
/// - enquanto a senha inicial não for trocada, nenhum endereço logado é
///   alcançável — a senha inicial é o WhatsApp da pessoa, número que circula no
///   grupo do clube, e sem esta trava ela viraria permanente.
///
/// Mora fora do provider do roteador de propósito: presa lá dentro, testá-la
/// exigiria montar a árvore de widgets e sobrescrever os providers de **toda**
/// tela de destino — e o que se quer afirmar é só o endereço resolvido. Aqui a
/// regra é uma função pura, e o teste dela não tem widget nem Supabase.
String? redirectFor({
  required Uri requested,
  required bool signedIn,
  required bool mustChangePassword,
  bool isPlatformAdmin = false,
  bool isMember = false,
}) {
  // The platform admin has no club of their own: `/clube` would show the "no
  // club" screen, and the admin area is not linked from anywhere.
  // REQ-001: each account lands on its own first screen: the member lands on the
  // activities to mark attendance (Presença tab, Marcar part). The platform admin
  // flag wins over the member one. The board lands on the pending approvals.
  final actsAsMember = isMember && !isPlatformAdmin;
  final landing = isPlatformAdmin
      ? Routes.admin
      : actsAsMember
      ? Routes.memberActivities
      : Routes.pendingApprovals;

  final path = requested.path;

  // O que abre sem sessão: a entrada, o aceite do convite, o pedido de
  // cadastro e todo o trecho público por slug — o link que circula no WhatsApp.
  //
  // **`/cadastrar-clube` saiu daqui.** Enquanto era público, qualquer pessoa
  // na internet cadastrava um clube. Agora só chega lá quem já entrou pelo
  // convite, e é o convite reivindicado que o banco cobra.
  // REQ-015: the access link opens without a session.
  final isPublic =
      path == Routes.home ||
      path == Routes.invite ||
      path == Routes.membershipRequest ||
      path == Routes.accessLink ||
      path.startsWith('/c/');

  // Rota logada sem sessão volta para a entrada guardando o destino, para
  // retomar depois de entrar.
  if (!signedIn && !isPublic) {
    return '${Routes.home}?destino=${Uri.encodeComponent(requested.toString())}';
  }

  // A troca da senha inicial não tem saída: qualquer endereço volta para ela. O
  // ranking público continua aberto — ele não depende de sessão, e quem só quer
  // ver a pontuação não deve esbarrar nisto.
  //
  // **As duas telas do cadastro ficam de fora, e é obrigatório que fiquem.** A
  // sessão nasce *no meio* do envio delas: em `/criar-conta` o `signUp` a abre
  // antes de o convite ser aceito, e em `/cadastrar-clube` ela já existe
  // enquanto o clube ainda não. Sem estas exceções, um desvio nesse instante
  // trocaria o formulário pela tela de senha e levaria junto o que a pessoa
  // digitou — a mesma tela sumindo no meio do envio que este arquivo já evitou
  // uma vez.
  if (mustChangePassword &&
      path != Routes.newPassword &&
      path != Routes.invite &&
      path != Routes.registerClub &&
      !path.startsWith('/c/')) {
    return Routes.newPassword;
  }

  // Trocada a senha, ninguém fica preso na tela de troca.
  if (!mustChangePassword && path == Routes.newPassword) {
    return signedIn ? landing : Routes.home;
  }

  // REQ-001: the board and admin areas are closed to the member, who goes back to
  // the activities to mark attendance (Presença tab, Marcar part). The member area
  // is closed to everyone else.
  if (signedIn && actsAsMember && (_isUnder(path, Routes.club) || _isUnder(path, Routes.admin))) {
    return landing;
  }
  // REQ-033
  if (signedIn && !actsAsMember && _isUnder(path, Routes.memberHome)) return landing;

  // Who is signed in does not stay on the sign-in screen: they go straight to
  // their first screen — the pending approvals of the board (REQ-001), or the
  // admin area for the platform admin — never to an in-between welcome screen.
  if (signedIn && path == Routes.home) {
    final destination = requested.queryParameters['destino'];
    return destination == null ? landing : Uri.decodeComponent(destination);
  }

  return null;
}

bool _isUnder(String path, String area) => path == area || path.startsWith('$area/');
