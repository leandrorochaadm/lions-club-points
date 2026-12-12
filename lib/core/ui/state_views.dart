import 'package:flutter/material.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/no_club_view.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppEmptyState,
        AppErrorState,
        AppIcons,
        AppLivingIllustration,
        AppLoadingList,
        AppSpacing,
        AppTone,
        Reveal,
        ThemeContext;

/// **Empty** state: says why there is nothing and offers the next action, under a living illustration.
///
/// No screen builds its own: there is a single pattern.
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
    return KeyedSubtree(
      key: StateViewsKeys.emptyView,
      child: _StateWithAction(
        state: AppEmptyState(
          title: title,
          message: hint,
          illustration: _Illustration(icon: icon),
        ),
        action: actionLabel != null && onAction != null
            ? AppButton(
                key: StateViewsKeys.emptyAction,
                label: actionLabel!,
                // Block body: a returned future would spin the button while the dialog it opens is up.
                onPressed: () {
                  onAction!();
                },
              )
            : null,
      ),
    );
  }
}

/// **Error** state: says what happened in plain words and offers to try again.
///
/// The message comes from the typed [Failure]. No screen builds error text from an SDK string.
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

    return KeyedSubtree(
      key: StateViewsKeys.errorView,
      child: _StateWithAction(
        state: AppErrorState(
          title: S.errorTitle,
          message: failure.message,
          illustration: _Illustration(icon: AppIcons.cloudOff.regular, tone: AppTone.danger),
          // The button is drawn below, so that it keeps its test key.
          onRetry: null,
        ),
        action: onRetry != null
            ? AppButton(
                key: StateViewsKeys.retry,
                label: S.tryAgain,
                onPressed: () {
                  onRetry!();
                },
                variant: AppButtonVariant.outline,
              )
            : null,
      ),
    );
  }
}

/// The living illustration breathing a single time, so it is at rest before a toast shown with it goes away.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon, this.tone = AppTone.info});

  final IconData icon;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(extensions: [...theme.extensions.values, context.motion.copyWith(ambientCycles: 1)]),
      child: AppLivingIllustration(icon: icon, tone: tone),
    );
  }
}

/// A package state with the app's own action button below it: the package gives its button no key.
class _StateWithAction extends StatelessWidget {
  const _StateWithAction({required this.state, required this.action});

  final Widget state;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // The scroll view keeps a long sentence or a large font from overflowing a short screen.
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            state,
            if (action != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s24, 0, AppSpacing.s24, AppSpacing.s24),
                child: Reveal(child: action!),
              ),
          ],
        ),
      ),
    );
  }
}

/// **Loading** state: a skeleton of the content instead of a centered spinner.
///
/// The screen should not jump when the data arrives, so the skeleton has the geometry of a list row. The package
/// shimmers it, and keeps it still when the device asks for less motion. It scrolls, so that many rows with a
/// large font never overflow.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({this.rows = 8, this.shrinkWrap = false, super.key});

  final int rows;

  /// Takes only the height of its rows, to sit inside a scrolling page.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: StateViewsKeys.listSkeleton,
    physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
    child: AppLoadingList(itemCount: rows),
  );
}
