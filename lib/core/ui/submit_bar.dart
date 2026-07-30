import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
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
class SubmitBar extends StatefulWidget {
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
  final VoidCallback onSubmit;

  /// Chamado uma vez, na transição enviando → sucesso.
  final VoidCallback? onSuccess;

  /// Recebe a falha que aponta um campo, para o formulário destacá-lo. Quando
  /// não informado, a falha cai na faixa.
  final void Function(FieldFailure failure)? onFieldError;

  /// Impedimento conhecido **antes** do toque — tipicamente [YearClosed].
  /// Desabilita o botão e mostra o motivo.
  final Failure? blockedBy;

  /// Regras do próprio formulário (campo obrigatório em branco, nenhum
  /// associado selecionado). Falso desabilita o botão sem exibir faixa.
  final bool enabled;

  /// Ação secundária à esquerda — 'Voltar' nos diálogos de confirmação.
  final Widget? secondary;

  /// Ação destrutiva (cancelar atividade, encerrar ano): botão na cor de erro.
  final bool destructive;

  @override
  State<SubmitBar> createState() => _SubmitBarState();
}

class _SubmitBarState extends State<SubmitBar> {
  /// `true` entre o toque no botão e a resposta.
  ///
  /// Sem isto, um notifier de escrita cujo `build` é assíncrono nasce em
  /// `AsyncLoading` e emite `AsyncData` logo em seguida — transição idêntica à
  /// de um envio bem-sucedido, que dispararia `onSuccess` e tiraria o usuário
  /// da tela antes de ele preencher qualquer coisa.
  bool _awaitingResult = false;

  void _submit() {
    _awaitingResult = true;
    widget.onSubmit();
  }

  @override
  void didUpdateWidget(SubmitBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Concluir exige duas condições, e cada uma barra um engano diferente:
    //
    // - **o toque**: sem ele, o `AsyncLoading` inicial de um notifier
    //   assíncrono viraria "sucesso" e tiraria o usuário da tela antes de ele
    //   preencher qualquer coisa;
    // - **o estado ter mudado**: sem isso, a validação do próprio formulário —
    //   que barra o envio antes de qualquer chamada, deixando o estado
    //   intacto — também pareceria sucesso.
    //
    // A checagem não pode exigir passar por `AsyncLoading`: um repositório que
    // responde na hora emite carregamento e resultado no mesmo quadro, e o
    // carregamento nunca chega a ser visto.
    if (widget.state.isLoading) return;
    if (!_awaitingResult) return;
    if (widget.state == oldWidget.state) return;
    _awaitingResult = false;

    final state = widget.state;

    // A checagem de erro vem primeiro: `AsyncError` **preserva o valor
    // anterior**, então `hasValue` continua verdadeiro depois de uma falha.
    // Inverter esta ordem faria a tela tratar erro como sucesso e sair do
    // formulário levando o que o usuário digitou.
    if (state.hasError) {
      final error = state.error;
      if (error is FieldFailure && error.field != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onFieldError?.call(error);
        });
      }
      return;
    }

    if (state.hasValue) {
      // Transição enviando → sucesso. Fora do build, porque onSuccess navega.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSuccess?.call();
      });
    }
  }

  /// A falha que merece faixa. Validação com campo apontado não entra aqui —
  /// ela é destacada no próprio campo.
  Failure? get _bannerFailure {
    if (widget.blockedBy != null) return widget.blockedBy;
    final error = widget.state.error;
    if (error is! Failure) return null;
    if (error is FieldFailure &&
        error.field != null &&
        widget.onFieldError != null) {
      return null;
    }
    return error;
  }

  bool get _isSubmitting => widget.state.isLoading;

  bool get _canSubmit =>
      widget.enabled && !_isSubmitting && widget.blockedBy == null;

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
