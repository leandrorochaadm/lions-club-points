import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:tekton_core/tekton_core.dart' show StateSwitcher;

/// The phases that [AsyncView] animates between.
enum _AsyncPhase { loading, error, data }

/// Fronteira **notifier → widget, para leitura**.
///
/// Substitui a tela conforme o estado do [AsyncValue]. É o único lugar do
/// aplicativo que faz `switch` sobre `AsyncValue` numa tela de leitura — se
/// outro arquivo estiver escrevendo `value.when(...)`, deveria estar usando
/// esta peça.
///
/// **Não use em formulário.** Trocar a tela por uma mensagem de erro leva
/// junto o que o usuário digitou. Em escrita, a peça é `SubmitBar`: o estado do
/// envio muda apenas o botão. `AsyncView` pode resolver o carregamento inicial
/// de um formulário (semeando-o com `initial`), mas nunca pode ficar entre o
/// usuário e o formulário depois que ele começou a preencher.
class AsyncView<T> extends ConsumerStatefulWidget {
  const AsyncView({
    required this.value,
    required this.data,
    this.onRetry,
    this.loading,
    super.key,
  });

  final AsyncValue<T> value;

  /// Conteúdo da tela quando o dado chegou.
  final Widget Function(T value) data;

  /// Recarrega — quase sempre `() => ref.invalidate(algumProvider)`.
  final VoidCallback? onRetry;

  /// Esqueleto exibido no primeiro carregamento. Por padrão, lista.
  final Widget? loading;

  @override
  ConsumerState<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends ConsumerState<AsyncView<T>> {
  /// Última falha emitida — é o que impede o evento de sair de novo a cada
  /// reconstrução.
  Failure? _reported;

  @override
  void initState() {
    super.initState();
    _reportIfFailed();
  }

  @override
  void didUpdateWidget(AsyncView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reportIfFailed();
  }

  /// Emite `error_shown` **na transição** para `AsyncError`, nunca do `build`.
  ///
  /// Medido no `build`, este número contaria quadro de rolagem, mudança de tema
  /// e reconstrução do pai — e a métrica de qualidade passaria a contar quadros
  /// em vez de falhas.
  void _reportIfFailed() {
    final error = widget.value.error;
    final failure = widget.value.hasError && error is Failure ? error : null;

    if (failure == null) {
      _reported = null;
      return;
    }
    if (_reported.runtimeType == failure.runtimeType) return;
    _reported = failure;

    // Fora do quadro: `didUpdateWidget` roda durante a construção do pai. É o
    // mesmo cuidado que o `SubmitBar` já toma para `onSuccess`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(telemetryProvider)
          .track(
            AppEvent.errorShown,
            props: {EventProps.reason: failureReasonOf(failure)},
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    // A refresh with a value in hand is still the data phase, inside the same switcher: otherwise the content
    // would be replaced by the skeleton, or remounted, and a seeded form would lose what was typed.
    final (phase, child) = value.isRefreshing && value.hasValue
        ? (_AsyncPhase.data, widget.data(value.requireValue))
        : switch (value) {
            AsyncData<T>(:final value) => (_AsyncPhase.data, widget.data(value)),
            AsyncError<T>(:final error) => (
              _AsyncPhase.error,
              KeyedSubtree(
                key: AsyncViewKeys.error,
                child: ErrorView(
                  // `AsyncError.error` é sempre uma Failure: o único throw do
                  // aplicativo é `ResultX.unwrap()`, que só lança Failure. O ramo de
                  // fallback existe para o erro de programação — um throw que
                  // escapou de outro lugar — e não deve ser alcançável em produção.
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: widget.onRetry,
                ),
              ),
            ),
            _ => (
              _AsyncPhase.loading,
              KeyedSubtree(key: AsyncViewKeys.loading, child: widget.loading ?? const ListSkeleton()),
            ),
          };

    return StateSwitcher(state: phase, child: child);
  }
}
