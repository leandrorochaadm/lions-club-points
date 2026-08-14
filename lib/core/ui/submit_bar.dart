import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

/// Fronteira **widget → notifier, para escrita**.
///
/// Barra fixa na parte de baixo da tela, ao alcance do polegar, com a ação
/// principal do formulário. Concentra todas as regras da escrita — nenhuma
/// delas é reimplementada por tela:
///
/// - **Nunca limpa nem recria o formulário por causa de erro.** O formulário
///   permanece intacto do começo ao fim; o estado do envio muda apenas o botão.
///   Na tela de marcar presença isso é requisito explícito do clube: o
///   secretário está de pé, na frente de todos, e a marcação não pode ser
///   perdida.
/// - **Duplo toque não envia duas vezes** — o botão desabilita enquanto envia.
/// - **A mensagem vem da [Failure]**, em faixa acima do botão, ao lado da ação
///   que falhou — não em diálogo que rouba o contexto.
/// - **[ValidationFailure] com campo apontado não vira faixa**: é devolvida ao
///   formulário por [onFieldError], que destaca o campo.
/// - **[YearClosed] desabilita o envio antes do toque**, via [blockedBy], com o
///   motivo visível — o usuário não preenche para só então descobrir que o ano
///   fechou.
/// - **Sucesso sai da tela** por [onSuccess] (navegar ou confirmar).
class SubmitBar extends ConsumerStatefulWidget {
  const SubmitBar({
    required this.label,
    required this.state,
    required this.onSubmit,
    this.onSuccess,
    this.onFieldError,
    this.blockedBy,
    this.enabled = true,
    this.secondary,
    this.destructive = false,
    super.key,
  });

  /// Rótulo do botão — 'Salvar presença', 'Lançar', 'Cadastrar e começar'.
  final String label;

  /// Estado do envio. `AsyncLoading` ocupa o botão; `AsyncError` vira faixa.
  final AsyncValue<void> state;

  /// Dispara o envio. Só é chamado quando o botão está habilitado.
  ///
  /// **Devolve `true` quando o envio realmente começou** e `false` quando o
  /// próprio formulário o barrou antes de chamar qualquer coisa — validação de
  /// campo reprovada, confirmação recusada no diálogo.
  ///
  /// A resposta não é detalhe de implementação: sem ela a barra teria de
  /// *adivinhar*, comparando o estado antes e depois. E a comparação erra nos
  /// dois sentidos. Um formulário `AsyncValue<void>` começa e termina em
  /// `AsyncData(null)` — valores iguais —, então um envio bem-sucedido cuja
  /// resposta chega antes do próximo quadro passa despercebido: o Flutter
  /// agrupa os dois `setState` num único `build`, o `AsyncLoading` do meio
  /// nunca é visto, e [onSuccess] jamais dispara. No sentido oposto, um
  /// formulário que barra na validação sem tocar no estado pareceria sucesso.
  final Future<bool> Function() onSubmit;

  /// Chamado uma vez, na transição enviando → sucesso.
  final VoidCallback? onSuccess;

  /// Recebe a falha que aponta um campo, para o formulário destacá-lo.
  ///
  /// **Devolve `true` quando o formulário reconheceu o campo** e o destacou.
  /// Devolvendo `false` — campo que aquela tela não tem —, a falha cai na
  /// faixa em vez de sumir. Sem esta resposta, um campo desconhecido era
  /// entregue ao formulário, que o exibia no campo errado ou o engolia: nos
  /// dois casos o usuário via o erro no lugar errado.
  ///
  /// Quando não informado, toda falha de campo cai na faixa.
  final bool Function(FieldFailure failure)? onFieldError;

  /// Impedimento conhecido **antes** do toque — tipicamente [YearClosed].
  /// Desabilita o botão e mostra o motivo.
  final Failure? blockedBy;

  /// Regras do próprio formulário (campo obrigatório em branco, nenhum
  /// associado selecionado). Falso desabilita o botão sem exibir faixa.
  final bool enabled;

  /// Ação secundária à esquerda — 'Voltar' nos diálogos de confirmação.
  final Widget? secondary;

  /// Ação destrutiva (cancelar participação, encerrar ano): botão na cor de erro.
  final bool destructive;

  @override
  ConsumerState<SubmitBar> createState() => _SubmitBarState();
}

class _SubmitBarState extends ConsumerState<SubmitBar> {
  /// `true` entre o toque no botão e a resposta.
  ///
  /// Carrega duas responsabilidades, e nenhuma delas depende do estado:
  ///
  /// - **barra o envio em duplicata**, já no primeiro toque. Depender de o
  ///   botão ficar desabilitado não basta: `onPressed` só vira nulo no próximo
  ///   quadro, e dois toques rápidos cabem no mesmo — o segundo ainda encontra
  ///   o botão vivo e envia de novo.
  /// - **delimita o que conta como conclusão.** Sem o toque, o `AsyncLoading`
  ///   inicial de um notifier assíncrono, que emite `AsyncData` logo em
  ///   seguida, seria lido como envio bem-sucedido e tiraria o usuário da tela
  ///   antes de ele preencher qualquer coisa.
  bool _awaitingResult = false;

  /// Falha de campo que o formulário não reconheceu — vai para a faixa.
  Failure? _unhandledFieldFailure;

  Future<void> _submit() async {
    // O guarda que realmente impede o envio duplicado — síncrono, antes de
    // qualquer quadro.
    if (_awaitingResult) return;
    setState(() {
      _awaitingResult = true;
      _unhandledFieldFailure = null;
    });

    final started = await widget.onSubmit();

    // Barrado pelo próprio formulário: nada foi enviado, e não há resultado a
    // esperar. Libera o botão para uma nova tentativa.
    if (mounted && !started) setState(() => _awaitingResult = false);
  }

  @override
  void didUpdateWidget(SubmitBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Concluir exige só o toque: `onSubmit` já respondeu se o envio começou, e
    // um envio que começou termina em `AsyncData` ou `AsyncError`.
    //
    // A checagem não pode exigir que o estado tenha mudado nem que ele tenha
    // passado por `AsyncLoading`: um repositório que responde antes do próximo
    // quadro emite carregamento e resultado no mesmo `build`, e um formulário
    // `AsyncValue<void>` volta ao mesmo `AsyncData(null)` de onde partiu.
    if (widget.state.isLoading) return;
    if (!_awaitingResult) return;
    _awaitingResult = false;

    final state = widget.state;

    // A checagem de erro vem primeiro: `AsyncError` **preserva o valor
    // anterior**, então `hasValue` continua verdadeiro depois de uma falha.
    // Inverter esta ordem faria a tela tratar erro como sucesso e sair do
    // formulário levando o que o usuário digitou.
    if (state.hasError) {
      final error = state.error;
      if (error is Failure) _reportShown(error);
      if (error is FieldFailure && error.field != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final destacado = widget.onFieldError?.call(error) ?? false;
          // Campo que a tela não conhece não pode sumir: vira faixa.
          if (!destacado) setState(() => _unhandledFieldFailure = error);
        });
      }
      return;
    }

    if (state.hasValue) {
      // Deu certo: a próxima falha é uma falha nova, mesmo sendo do mesmo tipo.
      _reported = null;
      // Transição enviando → sucesso. Fora do build, porque onSuccess navega.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSuccess?.call();
      });
    }
  }

  /// Última falha emitida — impede o evento de repetir por reconstrução.
  Failure? _reported;

  /// Emite `error_shown` na transição para a falha, e uma vez só.
  ///
  /// Fora do quadro, com `if (!mounted) return`: `didUpdateWidget` roda durante
  /// a construção do pai, e é o mesmo cuidado que `onSuccess` e `onFieldError`
  /// já tomam aqui.
  void _reportShown(Failure failure) {
    if (_reported.runtimeType == failure.runtimeType) return;
    _reported = failure;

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

  /// A falha que merece faixa. Validação com campo apontado não entra aqui —
  /// ela é destacada no próprio campo.
  Failure? get _bannerFailure {
    if (widget.blockedBy != null) return widget.blockedBy;
    // Campo recusado pelo formulário — já decidido no quadro anterior.
    if (_unhandledFieldFailure != null) return _unhandledFieldFailure;
    final error = widget.state.error;
    if (error is! Failure) return null;
    if (error is FieldFailure && error.field != null && widget.onFieldError != null) {
      return null;
    }
    return error;
  }

  /// Só o envio de verdade vira roda no botão. Um diálogo de confirmação
  /// aberto por [SubmitBar.onSubmit] deixa o botão desabilitado, mas sem roda:
  /// ali não há nada em andamento, é o usuário que está decidindo.
  bool get _isSubmitting => widget.state.isLoading;

  bool get _canSubmit => widget.enabled && !_isSubmitting && !_awaitingResult && widget.blockedBy == null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final failure = _bannerFailure;

    return Material(
      // Elevação 1 é o permitido em barra fixa.
      elevation: 1,
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failure != null) ...[
                KeyedSubtree(
                  key: SubmitBarKeys.errorBanner,
                  child: _FailureBanner(failure: failure),
                ),
                const SizedBox(height: AppTheme.space12),
              ],
              Row(
                children: [
                  if (widget.secondary != null) ...[
                    Expanded(
                      child: KeyedSubtree(
                        key: SubmitBarKeys.secondary,
                        child: widget.secondary!,
                      ),
                    ),
                    const SizedBox(width: AppTheme.space12),
                  ],
                  Expanded(
                    flex: widget.secondary == null ? 1 : 1,
                    child: _SubmitButton(
                      key: SubmitBarKeys.submit,
                      label: widget.label,
                      submitting: _isSubmitting,
                      destructive: widget.destructive,
                      onPressed: _canSubmit ? _submit : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.label,
    required this.submitting,
    required this.destructive,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool submitting;
  final bool destructive;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ElevatedButton(
      style: destructive
          ? ElevatedButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            )
          : null,
      // Botão desabilitado enquanto envia: é o que impede o envio em duplicata.
      onPressed: submitting ? null : onPressed,
      child: submitting
          ? SizedBox(
              height: AppTheme.space16,
              width: AppTheme.space16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.onPrimary,
              ),
            )
          : Text(label),
    );
  }
}

/// Faixa de erro do envio, acima do botão. Fica ao lado da ação que falhou.
class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.space12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: AppTheme.space8),
          Expanded(
            child: Text(
              failure.message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
