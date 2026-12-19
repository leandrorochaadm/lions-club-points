import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppBanner, AppButton, AppButtonVariant, AppFeedbackType, AppSpacing, ShakeOnError;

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
/// - **Duplo toque não envia duas vezes** — o botão trava até a resposta chegar.
/// - **O botão treme na falha e mostra o check quando a tela não navega**
///   (sem [onSuccess]).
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
    this.plain = false,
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

  /// Sem fundo e sem sombra: o botão fica direto sobre o fundo da tela, em vez de numa barra
  /// com cor de superfície. Para formulário no meio da tela, como o login.
  final bool plain;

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

  /// Aberto entre o toque e a resposta no `state`: é o que mantém o botão
  /// carregando, porque [SubmitBar.onSubmit] só diz que o envio começou.
  Completer<void>? _pending;

  /// O último toque foi barrado pelo formulário: nada de check.
  bool _barred = false;

  Future<void> _onPressed() async {
    // Nunca devolver um `Future` já completo com o envio no ar: viraria check.
    final open = _pending;
    if (open != null) return open.future;

    // Guardado antes do envio: o `didUpdateWidget` pode resolver antes de o
    // `onSubmit` responder.
    final pending = _pending = Completer<void>();
    // A falha pode chegar antes de alguém esperar por este `Future`.
    pending.future.ignore();
    final bool started;
    try {
      started = await _submit();
    } catch (_) {
      _pending = null;
      rethrow;
    }
    if (started) return pending.future;

    if (!mounted) return;
    // Terminar com erro faria o botão tremer; terminar sem erro mostraria o
    // check. Desliga o check e espera o botão ser redesenhado.
    setState(() => _barred = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) setState(() => _pending = null);
  }

  Future<bool> _submit() async {
    // O guarda que realmente impede o envio duplicado — síncrono, antes de
    // qualquer quadro.
    if (_awaitingResult) return false;
    setState(() {
      _barred = false;
      _awaitingResult = true;
      _unhandledFieldFailure = null;
    });

    final started = await widget.onSubmit();

    // Barrado pelo próprio formulário: nada foi enviado, e não há resultado a
    // esperar. Libera o botão para uma nova tentativa.
    if (mounted && !started) setState(() => _awaitingResult = false);
    return started;
  }

  void _resolvePending({required bool failed}) {
    final pending = _pending;
    if (pending == null || pending.isCompleted) return;
    _pending = null;
    if (failed) {
      pending.completeError(const _SubmitFailed());
    } else {
      pending.complete();
    }
  }

  void _onButtonError(Object error, StackTrace stack) {
    // A falha do envio já está na faixa ou no campo.
    if (error is _SubmitFailed) return;
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'submit_bar'));
  }

  @override
  void dispose() {
    _resolvePending(failed: false);
    super.dispose();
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
      _resolvePending(failed: true);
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
      _resolvePending(failed: false);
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

  /// Com o envio no ar o toque continua ligado: o próprio [AppButton] trava e
  /// mostra o carregando até o `Future` terminar.
  bool get _canSubmit =>
      widget.enabled && widget.blockedBy == null && (_pending != null || (!_isSubmitting && !_awaitingResult));

  /// O [AppButton] gira a roda assim que recebe o `Future`, mas a roda é só do
  /// envio de verdade. Enquanto o formulário ainda confere ou pergunta, ele fica
  /// escondido (sem perder o estado nem animar) atrás de um botão parado.
  Widget _button() {
    final waiting = _pending != null && !_isSubmitting;
    final variant = widget.destructive ? AppButtonVariant.danger : AppButtonVariant.primary;
    return Stack(
      children: [
        Visibility(
          visible: !waiting,
          maintainState: true,
          child: AppButton(
            label: widget.label,
            onPressed: _canSubmit ? _onPressed : null,
            variant: variant,
            expand: true,
            showSuccess: widget.onSuccess == null && !_barred,
            successLabel: S.submitDone,
            onError: _onButtonError,
          ),
        ),
        if (waiting) AppButton(label: widget.label, onPressed: null, variant: variant, expand: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final failure = _bannerFailure;

    return Material(
      // Elevação 1 é o permitido em barra fixa.
      elevation: widget.plain ? 0 : 1,
      color: widget.plain ? Colors.transparent : theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failure != null) ...[
                KeyedSubtree(
                  key: SubmitBarKeys.errorBanner,
                  child: _FailureBanner(failure: failure),
                ),
                const SizedBox(height: AppSpacing.s12),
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
                    const SizedBox(width: AppSpacing.s12),
                  ],
                  Expanded(
                    flex: widget.secondary == null ? 1 : 1,
                    child: KeyedSubtree(key: SubmitBarKeys.submit, child: _button()),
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

final class _SubmitFailed implements Exception {
  const _SubmitFailed();
}

/// Faixa de erro do envio, acima do botão. Fica ao lado da ação que falhou.
class _FailureBanner extends StatefulWidget {
  const _FailureBanner({required this.failure});

  final Failure failure;

  @override
  State<_FailureBanner> createState() => _FailureBannerState();
}

class _FailureBannerState extends State<_FailureBanner> {
  /// Nulo no primeiro quadro: [ShakeOnError] só treme quando o valor muda.
  Failure? _trigger;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _trigger = widget.failure);
    });
  }

  @override
  void didUpdateWidget(_FailureBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.failure != widget.failure) _trigger = widget.failure;
  }

  @override
  Widget build(BuildContext context) => ShakeOnError(
    trigger: _trigger,
    child: AppBanner(message: widget.failure.message, type: AppFeedbackType.error),
  );
}
