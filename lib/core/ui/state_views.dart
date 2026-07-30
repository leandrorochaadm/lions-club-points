import 'package:flutter/material.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/no_club_view.dart';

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
          padding: const EdgeInsets.all(AppTheme.space32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: AppTheme.space16),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (hint != null) ...[
                const SizedBox(height: AppTheme.space8),
                Text(
                  hint!,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppTheme.space24),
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
          padding: const EdgeInsets.all(AppTheme.space32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: AppTheme.space16),
              Text(
                S.errorTitle,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.space8),
              Text(
                failure.message,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppTheme.space24),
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
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({this.rows = 8, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.separated(
      key: StateViewsKeys.listSkeleton,
      padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
      itemCount: rows,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (_, _) => Semantics(
        label: S.loading,
        child: SizedBox(
          height: AppTheme.listRowHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.space12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Bar(color: color, width: 180, height: 14),
                const SizedBox(height: AppTheme.space8),
                _Bar(color: color, width: 120, height: 11),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.width, required this.height});

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppTheme.space4),
    ),
  );
}
