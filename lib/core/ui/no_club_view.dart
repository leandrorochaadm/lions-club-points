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
class NoClubView extends ConsumerStatefulWidget {
  const NoClubView({super.key});

  @override
  ConsumerState<NoClubView> createState() => _NoClubViewState();
}

class _NoClubViewState extends ConsumerState<NoClubView> {
  @override
  void initState() {
    super.initState();
    // A limpeza acontece **na detecção**, não quando a pessoa toca no botão.
    //
    // Depender do toque deixaria o furo aberto no caso mais provável: o
    // usuário leigo lê a tela e fecha a aba. A conta órfã continuaria dona da
    // identidade Google, e o "Usar a minha conta Google" da tela de primeiro
    // acesso seria recusado semanas depois, sem ninguém ligar uma coisa à
    // outra.
    //
    // **Sem deslogar aqui de propósito.** Apagar a conta no servidor não
    // derruba o token que o navegador já tem, então a tela continua no ar para
    // ser lida. Sair automaticamente faria o roteador levar embora a
    // explicação antes de alguém terminar de ler.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authRepositoryProvider).deleteOrphanAccount();
    });
  }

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
                      // Segunda tentativa, para o caso de a primeira ter caído
                      // na rede. Precisa vir antes do `signOut`: só há sessão
                      // para autorizar a exclusão enquanto ela existe.
                      //
                      // O resultado é ignorado nos dois lugares: se a limpeza
                      // falhar, sair continua sendo o certo a fazer, e a
                      // `IdentityTaken` cobre o que sobrar.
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
