import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// A conta entrou, mas não está ligada a clube nenhum.
///
/// O caso real é o cadastro de clube interrompido no meio: a conta nasceu, e
/// a aba fechou antes de o clube ser criado.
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
/// limpeza foi para o botão, onde havia uma pessoa confirmando — e saiu
/// também dali. A tela não apaga conta em momento algum: só desloga.
class NoClubView extends ConsumerStatefulWidget {
  const NoClubView({super.key});

  @override
  ConsumerState<NoClubView> createState() => _NoClubViewState();
}

class _NoClubViewState extends ConsumerState<NoClubView> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // **Nada de `AsyncView` aqui, e não é descuido.** Esta tela já é montada
    // dentro do `ErrorView`, ou seja, no ramo de erro de outra leitura. Um
    // `AsyncView` produziria erro dentro de erro: a explicação e o botão de
    // sair seriam trocados por um "Não foi possível carregar / Tentar de novo"
    // que repetiria uma leitura já falha — exatamente a tela que esta classe
    // existe para evitar.
    //
    // Carregando ou falhando, portanto, o botão não aparece. Isso **não** é o
    // mesmo que decidir "não tem convite": é não afirmar o que ainda não se
    // sabe. Quem tem convite e esbarrou numa falha de rede continua com o
    // caminho pelo link recebido, e o portão de verdade é a tela de cadastro,
    // que faz a leitura de novo.
    final invite = ref.watch(founderInviteProvider).value ?? FounderInvite.none;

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
                  Text(
                    invite.canRegisterClub ? S.noClubWhatToDo : S.noClubNoInviteWhatToDo,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppTheme.space32),
                  // **A ação principal é continuar, não sair** — para quem tem
                  // convite de fundador em mãos. É a pessoa que criou a conta e
                  // ainda não cadastrou o clube, e para ela a saída é seguir.
                  //
                  // **Sem convite, o botão não existe.** Oferecê-lo mandaria a
                  // pessoa preencher sete campos para tomar a recusa do banco
                  // no fim — e o caso é real: quem teve o aceite de um convite
                  // de parceiro recusado fica com conta em pé, sem clube, e
                  // caía exatamente aqui.
                  if (invite.canRegisterClub) ...[
                    ElevatedButton(
                      key: NoClubViewKeys.registerClub,
                      onPressed: () => context.go(Routes.registerClub),
                      child: const Text(S.noClubRegisterClub),
                    ),
                    const SizedBox(height: AppTheme.space8),
                  ],
                  // Sair é secundário para quem pode cadastrar, e a ação
                  // principal para quem não pode.
                  TextButton(
                    key: NoClubViewKeys.signOut,
                    onPressed: () async {
                      final auth = ref.read(authRepositoryProvider);
                      // **Só sai.** Esta tela não apaga mais conta nenhuma —
                      // nem no `initState`, nem no botão. O que precisar de
                      // limpeza se resolve à mão, pelo SQL Editor.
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
