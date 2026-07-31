import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

/// A conta entrou, mas não está ligada a clube nenhum.
///
/// O caso real é quase sempre o mesmo: a pessoa tocou em "Entrar com o Google"
/// antes de ligar o Google ao acesso dela, e o provedor criou uma conta nova
/// com o e-mail do Gmail.
///
/// **Não é uma falha de carregamento.** Por isso o `ErrorView` desvia para cá
/// em vez de montar o erro comum: ali o título seria "Não foi possível
/// carregar" e a única ação, "Tentar de novo" — que repete o que já não
/// funcionou. Aqui o estado é legítimo e tem uma saída certa, então a tela
/// mostra o caminho em vez de um erro.
///
/// Quem exibe é o `ErrorView`, não cada página: assim o desvio vale para as
/// doze telas que dependem do clube atual, e não só para o ranking.
///
/// É `Material`, e não `Scaffold`, porque entra no lugar do **conteúdo** de uma
/// tela que já tem o seu — dois `Scaffold` empilhados dariam duas barras.
/// **Esta tela não apaga conta sozinha, e não deve voltar a apagar.**
///
/// Ela já fez isso: a limpeza rodava no `initState`, "na detecção", para
/// alcançar quem lê a tela e fecha a aba. O raciocínio tinha um furo — a tela
/// não sabe que a conta é órfã, ela sabe que **uma leitura devolveu "não
/// encontrado"**. E `NotFound` aqui vem de um `.single()` sem linha, que é
/// também o que a RLS produz quando esconde a linha, e o que uma sessão ainda
/// não propagada produz logo depois do cadastro. Nesse último caso a conta
/// recém-criada era apagada segundos depois de nascer, e a pessoa descobria
/// pelo login que não funcionava mais.
///
/// Apagar conta é irreversível; errar o palpite custa o acesso de alguém. A
/// limpeza ficou no botão, onde há uma pessoa confirmando que é este o caso.
class NoClubView extends ConsumerStatefulWidget {
  const NoClubView({super.key});

  @override
  ConsumerState<NoClubView> createState() => _NoClubViewState();
}

class _NoClubViewState extends ConsumerState<NoClubView> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTheme.maxContentWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.space32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.group_off_outlined,
                    size: 40,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppTheme.space16),
                  Text(
                    S.noClubTitle,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.space16),
                  Text(S.noClubExplanation, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppTheme.space12),
                  Text(S.noClubWhatToDo, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppTheme.space32),
                  // A ação que resolve, e não um "tentar de novo" que repete o
                  // mesmo caminho: sair desta conta e entrar pela que tem o
                  // clube.
                  ElevatedButton(
                    key: NoClubViewKeys.signOut,
                    onPressed: () async {
                      final auth = ref.read(authRepositoryProvider);
                      // A limpeza da conta órfã acontece aqui, e só aqui.
                      // Precisa vir antes do `signOut`: só há sessão para
                      // autorizar a exclusão enquanto ela existe.
                      //
                      // O resultado é ignorado: se a limpeza falhar, sair
                      // continua sendo o certo a fazer, e a `IdentityTaken`
                      // cobre o que sobrar. A trava de verdade está no banco —
                      // `delete_orphan_account` recusa conta que tenha
                      // vínculo com clube.
                      await auth.deleteOrphanAccount();
                      await auth.signOut();
                      if (context.mounted) context.go(Routes.home);
                    },
                    child: const Text(S.noClubSignOut),
                  ),
                  const SizedBox(height: AppTheme.space16),
                  Text(
                    S.noClubFootnote,
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
