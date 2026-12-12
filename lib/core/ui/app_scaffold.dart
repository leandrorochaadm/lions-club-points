import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:tekton_core/tekton_core.dart' show AppIconButton, AppIcons, Reveal;

/// Andaime padrão de todas as telas.
///
/// Mobile first: uma coluna, referência de 360 px, e em telas maiores o mesmo
/// layout limitado a 640 px e centralizado — sem layout paralelo de duas
/// colunas, que dobraria a manutenção para um uso secundário.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.body,
    this.title,
    this.titleWidget,
    this.actions,
    this.bottomBar,
    this.drawer,
    this.floatingActionButton,
    this.showBack = true,
    super.key,
  });

  final Widget body;
  final String? title;

  /// Cabeçalho com mais de uma linha — no ranking, nome do clube e ano.
  final Widget? titleWidget;
  final List<Widget>? actions;

  /// Ação principal ao alcance do polegar. Quase sempre um `SubmitBar`.
  final Widget? bottomBar;
  final Widget? drawer;

  /// Botão flutuante: criar registro novo é sempre por ele (regra 16 do `CLAUDE.md`).
  final Widget? floatingActionButton;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: AppScaffoldKeys.scaffold,
      appBar: (title != null || titleWidget != null)
          ? AppBar(
              title: titleWidget ?? Text(title!),
              actions: actions,
              // A gaveta tem precedência: onde ela existe, o canto esquerdo é o
              // menu, e o `AppBar` monta o ícone sozinho.
              automaticallyImplyLeading: drawer != null,
              leading: drawer != null ? null : _leading(context),
            )
          : null,
      drawer: drawer,
      // Toda tela respeita a área segura sem precisar lembrar disso. Com `AppBar`
      // o `Scaffold` já tira o recuo de cima do corpo, e com barra de baixo, o de
      // baixo: o `SafeArea` só age onde falta e nunca dobra o recuo.
      body: SafeArea(
        child: _Centered(
          // Fade only: a rise would push the body into the bottom inset while it plays.
          child: Reveal(id: title == null ? null : 'scaffold-$title', offsetY: 0, child: body),
        ),
      ),
      floatingActionButton: floatingActionButton,
      // `shrinkWrap` é obrigatório na barra inferior: sem ele o `Align` se
      // expande até a altura máxima disponível e o corpo da tela fica com
      // altura zero — a lista some sem erro nenhum.
      bottomNavigationBar: bottomBar == null ? null : _Centered(shrinkWrap: true, child: bottomBar!),
    );
  }

  /// Seta de voltar.
  ///
  /// Não basta olhar a pilha do `Navigator`: no iPhone o app roda instalado, em
  /// tela cheia, **sem** botão de voltar do sistema e sem a barra do navegador
  /// — e quem abre um link direto (o caso do WhatsApp) chega com a pilha vazia.
  /// Então, quando não há para onde voltar, a seta vai para o endereço pai;
  /// só desaparece de fato nas telas que são fim de linha.
  Widget? _leading(BuildContext context) {
    if (!showBack) return null;

    final router = GoRouter.maybeOf(context);
    // `ModalRoute.of` — e não `Navigator.of(context).canPop()`: além de
    // responder o mesmo, ele **registra dependência** na rota, então mudar a
    // pilha reconstrói este `AppScaffold`. Lendo do `Navigator` a seta ficaria
    // congelada no que era verdade na primeira montagem.
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final parent = Routes.parentOf(router?.state.uri.path ?? '');
    if (!canPop && parent == null) return null;

    return AppIconButton(
      key: AppScaffoldKeys.backButton,
      icon: AppIcons.chevronLeft.regular,
      tooltip: S.back,
      onPressed: () {
        // Voltar pela pilha do roteador mantém a URL em dia — é o que faz o
        // botão do navegador e o gesto do iOS contarem a mesma história.
        if (router != null && router.canPop()) return router.pop();
        if (canPop) return Navigator.of(context).pop();
        router?.go(parent!);
      },
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child, this.shrinkWrap = false});

  final Widget child;

  /// Encolhe à altura do filho, em vez de ocupar todo o espaço disponível.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: shrinkWrap ? 1 : null,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: LionsSizes.maxContentWidth),
      child: child,
    ),
  );
}
