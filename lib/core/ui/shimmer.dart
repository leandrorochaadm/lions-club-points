import 'package:flutter/material.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

/// Brilho que atravessa um esqueleto de carregamento.
///
/// Existe por um motivo de percepção, não de enfeite: esqueleto **parado** é
/// indistinguível de tela travada. O usuário não sabe se o aplicativo está
/// buscando dado ou se morreu, e o reflexo é recarregar a página. O brilho em
/// movimento responde a pergunta antes de ela ser feita.
///
/// É **um** ticker para o esqueleto inteiro: o gradiente é aplicado por
/// [ShaderMask] sobre a subárvore, e não por barra. Oito linhas de esqueleto
/// custam a mesma animação que uma.
///
/// Quem ligou "reduzir movimento" no sistema recebe a subárvore sem brilho —
/// a decisão vem de [MediaQuery.disableAnimationsOf], não de uma flag do app.
class Shimmer extends StatefulWidget {
  const Shimmer({required this.child, super.key});

  final Widget child;

  /// Uma volta completa do brilho. Devagar o bastante para não pulsar, rápido
  /// o bastante para o olho registrar movimento em uma tela de 60 px de linha.
  static const Duration period = Duration(milliseconds: 1400);

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  // Criado no `initState`, e não como `late final`: um campo preguiçoso que o
  // `build` pode não tocar (é o caso de "reduzir movimento") acabaria sendo
  // criado pelo próprio `dispose`, montando um Ticker durante o desmonte.
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Shimmer.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The ticker belongs to this state, so the TickerMode below does not mute it.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // `TickerMode` para o relógio de forma declarativa — o `build` não pode
    // chamar `stop()` como efeito colateral.
    if (MediaQuery.disableAnimationsOf(context)) {
      return TickerMode(enabled: false, child: widget.child);
    }

    final scheme = Theme.of(context).colorScheme;
    // O brilho é o próprio fundo da superfície, não branco: em tema claro ou
    // escuro ele continua sendo "um tom mais claro que a barra".
    final base = scheme.surfaceContainerHighest;
    final highlight = Color.alphaBlend(
      scheme.surface.withValues(alpha: 0.65),
      base,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
        key: StateViewsKeys.shimmer,
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [base, highlight, base],
          stops: const [0.1, 0.5, 0.9],
          transform: _SlidingGradient(_controller.value),
        ).createShader(bounds),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Desloca o gradiente da esquerda para a direita conforme [progress] (0 → 1).
///
/// O passeio vai de `-2` a `+2` da largura: nos extremos o gradiente está
/// inteiramente fora de cena, o que dá a pausa entre duas passadas — sem ela o
/// brilho reaparece com um salto na borda esquerda.
class _SlidingGradient extends GradientTransform {
  const _SlidingGradient(this.progress);

  final double progress;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (progress * 4 - 2), 0, 0);
}
