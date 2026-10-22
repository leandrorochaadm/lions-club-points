import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

/// A saída do sistema — encerrar a sessão e voltar para a entrada.
///
/// **Um lugar só, porque são dois passos e a ordem importa.** Encerrar a sessão
/// sem sair da rota deixa a tela logada no ar, agora sem sessão para carregar
/// nada; sair da rota sem encerrar a sessão devolve o usuário ao sistema no
/// próximo toque. Estava escrito à mão na gaveta do clube e na tela de quem
/// ainda não tem clube — e faltava inteiro na área do administrador.
Future<void> signOutAndGoHome(BuildContext context, WidgetRef ref) async {
  await ref.read(authRepositoryProvider).signOut();
  // Depois do `await` o widget pode já ter saído da árvore.
  if (context.mounted) context.go(Routes.home);
}

/// Botão de sair para a `AppBar`, nas telas que **não têm gaveta**.
///
/// Onde existe `ClubMenu`, a saída é um item dela, junto das outras opções de
/// configuração. A área do administrador tem duas telas e nenhum menu: sem este
/// botão, quem entra como administrador da plataforma não tem por onde sair.
///
/// Ícone com `tooltip`, e não `IconButton` mudo: o rótulo em texto é o que
/// nomeia a ação para leitor de tela.
class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    key: SignOutKeys.button,
    icon: const Icon(Icons.logout),
    tooltip: S.signOut,
    onPressed: () => signOutAndGoHome(context, ref),
  );
}
