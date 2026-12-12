import 'package:flutter/material.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/no_club_view.dart';
import 'package:lions_club_points/core/ui/shimmer.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing;
import 'package:lions_club_points/core/theme/lions_sizes.dart';

/// Estado **vazio**: explica por que está vazio e oferece a ação seguinte.
///
/// Nenhuma tela inventa o seu — o padrão é único.
class EmptyView extends StatelessWidget {
  const EmptyView({
    required this.icon,
    required this.title,
    this.hint,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return KeyedSubtree(
      key: StateViewsKeys.emptyView,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: AppSpacing.s16),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (hint != null) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(
                  hint!,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.s24),
                ElevatedButton(
                  key: StateViewsKeys.emptyAction,
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Estado de **erro**: diz o que houve em linguagem comum e oferece tentar de
/// novo.
///
/// A mensagem vem da [Failure] tipada. Nenhuma tela monta texto de erro a
/// partir de string do SDK.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.failure, this.onRetry, super.key});

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // Conta sem clube não é falha de carregamento: é um estado legítimo, com
    // uma saída certa. O desvio mora aqui, e não em cada página, porque são
    // doze as telas que dependem do clube atual — e a décima terceira também
    // precisa acertar.
    if (failure is NoClubForAccount) return const NoClubView();

    final theme = Theme.of(context);
    return KeyedSubtree(
      key: StateViewsKeys.errorView,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                S.errorTitle,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                failure.message,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.s24),
                OutlinedButton(
                  key: StateViewsKeys.retry,
                  onPressed: onRetry,
                  child: const Text(S.tryAgain),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Estado **carregando**: esqueleto do conteúdo, não roda-gigante centralizada.
///
/// A tela não deve "pular" quando os dados chegam — por isso o esqueleto imita
/// a altura da linha de lista real.
///
/// O esqueleto é percorrido por um [Shimmer]: parado, ele passa por tela
/// travada. As larguras variam por linha porque oito pares idênticos leem como
/// imagem congelada, e não como lista sendo preenchida.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({this.rows = 8, this.shrinkWrap = false, super.key});

  final int rows;

  /// Takes only the height of its rows, to sit inside a scrolling page.
  final bool shrinkWrap;

  /// Fração da largura útil de cada barra, ciclada pelo índice da linha.
  static const List<(double, double)> _widths = [
    (0.60, 0.38),
    (0.72, 0.30),
    (0.48, 0.42),
    (0.66, 0.34),
  ];

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Shimmer(
      child: ListView.separated(
        key: StateViewsKeys.listSkeleton,
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        itemCount: rows,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (_, index) {
          final (wide, narrow) = _widths[index % _widths.length];
          return Semantics(
            label: S.loading,
            child: SizedBox(
              height: LionsSizes.listRowHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Bar(color: color, widthFactor: wide, height: 14),
                    const SizedBox(height: AppSpacing.s8),
                    _Bar(color: color, widthFactor: narrow, height: 11),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.color,
    required this.widthFactor,
    required this.height,
  });

  final Color color;

  /// Fração da largura disponível — não pixel fixo. Em 360 px a barra de 0,72
  /// ocupa o mesmo tanto do olhar que em 640 px.
  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: Alignment.centerLeft,
    widthFactor: widthFactor,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.s4),
      ),
    ),
  );
}
