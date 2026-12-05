import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// How many confetti pieces a burst throws: few, so it stays light.
const int _particleCount = 24;

/// Fixed seed: the burst looks the same every time, and tests are stable.
const int _seed = 80;

/// How many times [AppMotion.slow] the burst lasts: pieces need a little time to fall and be seen.
const int _slowSteps = 2;

/// Size of a confetti piece, as a share of the shortest side of the area.
const double _pieceShare = 0.018;

/// How far a piece flies from the center, as a share of the shortest side of the area.
const double _reachShare = 0.45;

/// How far a piece falls by the end, as a share of the height of the area.
const double _fallShare = 0.35;

/// A light confetti burst that plays once when it is inserted and then draws nothing.
///
/// Few pieces in the colors of the `ColorScheme`, lasting a multiple of `AppMotion.slow`. It never takes touches nor
/// is read by the screen reader. With "reduce motion" on, it draws nothing at all. [onDone] is called once, when the
/// burst ends (at once when there is nothing to play).
///
/// Candidate to move to the tekton_core package, where the gamification guidance expects it.
// REQ-080
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key, this.play = true, this.onDone});

  /// Whether the burst plays when it is inserted.
  final bool play;

  final VoidCallback? onDone;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst> with SingleTickerProviderStateMixin {
  // Created up front: creating it lazily in dispose would look up the context after it is gone.
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  bool _started = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decided once, on insertion: rebuilding the screen never plays it again.
    if (_started) return;
    _started = true;
    if (!widget.play || context.reduceMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone?.call());
      return;
    }
    final colors = context.colors;
    _particles = _Particle.scatter([colors.primary, colors.secondary, colors.tertiary, colors.primaryContainer]);
    _playing = true;
    _controller.duration = context.motion.slow * _slowSteps;
    _controller.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _playing = false);
      widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_playing) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          key: CelebrationBurstKeys.particles,
          size: Size.infinite,
          painter: _BurstPainter(_particles, _controller),
        ),
      ),
    );
  }
}

/// One confetti piece: where it flies to, how it spins and its color.
class _Particle {
  const _Particle({required this.angle, required this.reach, required this.spin, required this.color});

  /// Scatters [_particleCount] pieces around the circle, colors taken in turn from [palette].
  static List<_Particle> scatter(List<Color> palette) {
    final random = math.Random(_seed);
    return [
      for (var i = 0; i < _particleCount; i++)
        _Particle(
          angle: (i / _particleCount) * 2 * math.pi + random.nextDouble() * 0.4,
          reach: 0.5 + random.nextDouble() * 0.5,
          spin: (random.nextDouble() - 0.5) * 4 * math.pi,
          color: palette[i % palette.length],
        ),
    ];
  }

  final double angle;

  /// Share of the full reach this piece flies.
  final double reach;

  /// Turns over the whole burst, in radians.
  final double spin;

  final Color color;
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.particles, this.progress) : super(repaint: progress);

  final List<_Particle> particles;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    // Flies out fast and slows down, then fades away in the second half.
    final out = Curves.easeOutCubic.transform(t);
    final opacity = t < 0.5 ? 1.0 : 1 - (t - 0.5) * 2;
    final shortest = size.shortestSide;
    final piece = shortest * _pieceShare;
    final center = size.center(Offset.zero);
    final paint = Paint();
    for (final particle in particles) {
      final distance = shortest * _reachShare * particle.reach * out;
      final position =
          center +
          Offset(
            math.cos(particle.angle) * distance,
            math.sin(particle.angle) * distance + size.height * _fallShare * t * t,
          );
      paint.color = particle.color.withValues(alpha: particle.color.a * opacity);
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(particle.spin * t)
        ..drawRect(Rect.fromCenter(center: Offset.zero, width: piece, height: piece * 0.5), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.particles != particles;
}
