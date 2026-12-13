import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AnimatedCount,
        AppHaptic,
        AppRadius,
        AppSpacing,
        CelebratePop,
        CelebrationBurst,
        Reveal,
        TabularText,
        ThemeContext;

/// The celebration of the approved attendances: a band over the screen with "+X pontos" counting from 0 to X, a
/// light confetti behind it and a short vibration when the count ends. It leaves on its own after [visibleFor], or
/// when touched, and then calls [onDismissed] once.
///
/// With "reduce motion" on, the band shows up in place with the final value, no count and no confetti; the
/// vibration stays.
// REQ-080
class ApprovalCelebration extends StatefulWidget {
  const ApprovalCelebration({required this.points, this.onDismissed, super.key});

  /// How long the celebration stays on the screen before leaving on its own.
  static const Duration visibleFor = Duration(seconds: 4); // ui-lint: ignore UI002 reading time, not an animation

  /// The sum of the points celebrated.
  final int points;

  final VoidCallback? onDismissed;

  @override
  State<ApprovalCelebration> createState() => _ApprovalCelebrationState();
}

class _ApprovalCelebrationState extends State<ApprovalCelebration> with SingleTickerProviderStateMixin {
  late final AnimationController _exit = AnimationController(vsync: this);
  Timer? _leaveTimer;
  bool _reduceMotion = false;
  bool _counted = false;
  bool _leaving = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _leaveTimer = Timer(ApprovalCelebration.visibleFor, _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.reduceMotion;
    _exit.duration = context.duration((m) => m.exit);
  }

  @override
  void dispose() {
    _leaveTimer?.cancel();
    _exit.dispose();
    super.dispose();
  }

  /// The count reached the total: the phrase pops and the device vibrates once.
  void _onCounted() {
    if (!mounted || _counted) return;
    setState(() => _counted = true);
    unawaited(AppHaptic.success.play());
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _leaveTimer?.cancel();
    unawaited(
      _exit.forward().whenComplete(() {
        if (!mounted) return;
        setState(() => _gone = true);
        widget.onDismissed?.call();
      }),
    );
  }

  double _finalPhraseWidth(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: S.approvalCelebration(widget.points), style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();
    final colors = context.colors;
    final style = context.text.headlineSmall?.copyWith(color: colors.onPrimaryContainer).tabular;

    final band = GestureDetector(
      key: GamificationKeys.approvalCelebration,
      onTap: _leave,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The confetti spreads around the band, behind the text.
          const Positioned(
            left: -AppSpacing.s48,
            right: -AppSpacing.s48,
            top: -AppSpacing.s48,
            bottom: -AppSpacing.s48 * 2,
            // The screen vibrates once on its own, when the count or the check ends (REQ-080, REQ-084).
            child: CelebrationBurst(particlesKey: CelebrationBurstKeys.particles, haptic: null),
          ),
          Material(
            color: colors.primaryContainer,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.all),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24, vertical: AppSpacing.s16),
              child: Semantics(
                label: S.approvalCelebration(widget.points),
                liveRegion: true,
                child: ExcludeSemantics(
                  // As wide as the final phrase from the first frame: the band keeps its place while the digits
                  // grow ("+9" to "+10").
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: _finalPhraseWidth(context, style)),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: CelebratePop(
                        trigger: _counted,
                        haptic: null,
                        child: AnimatedCount(
                          value: widget.points.toDouble(),
                          from: 0,
                          // A double, so that the count is not rounded: the total only shows on the last frame, when `onDone` fires.
                          format: (v) => S.approvalCelebration(widget.points, shown: v.floor()),
                          style: style,
                          onDone: _onCounted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: FadeTransition(
            opacity: ReverseAnimation(_exit),
            // The one entrance of the celebration; under "reduce motion" it appears in place.
            child: _reduceMotion ? band : Reveal(child: band),
          ),
        ),
      ),
    );
  }
}
