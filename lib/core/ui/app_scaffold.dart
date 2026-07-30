import 'package:flutter/material.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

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
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      key: AppScaffoldKeys.scaffold,
      appBar: (title != null || titleWidget != null)
          ? AppBar(
              title: titleWidget ?? Text(title!),
              actions: actions,
              automaticallyImplyLeading: showBack && canPop,
            )
          : null,
      drawer: drawer,
      body: _Centered(child: body),
      // `shrinkWrap` é obrigatório na barra inferior: sem ele o `Align` se
      // expande até a altura máxima disponível e o corpo da tela fica com
      // altura zero — a lista some sem erro nenhum.
      bottomNavigationBar: bottomBar == null
          ? null
          : _Centered(shrinkWrap: true, child: bottomBar!),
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
      constraints: const BoxConstraints(maxWidth: AppTheme.maxContentWidth),
      child: child,
    ),
  );
}
