import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing, CelebrationBurst, SuccessCheck, ThemeContext;

/// "Tudo em dia!" with the check mark drawn beside it, a light confetti behind them and one vibration when the check
/// is fully drawn. It takes the place of the empty message once the board decided the last pending approval.
///
/// With "reduce motion" on, it shows up still: the check already drawn and no confetti; the vibration stays.
// REQ-084
class QueueClearedCelebration extends StatefulWidget {
  const QueueClearedCelebration({super.key});

  @override
  State<QueueClearedCelebration> createState() => _QueueClearedCelebrationState();
}

class _QueueClearedCelebrationState extends State<QueueClearedCelebration> with SingleTickerProviderStateMixin {
  // Follows the drawing of the check, to vibrate on the frame it ends. Created up front: creating it lazily in
  // dispose would look up the context after it is gone.
  late final AnimationController _drawing;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _drawing = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Plays once, on insertion: rebuilding the screen never plays it again.
    if (_started) return;
    _started = true;
    if (context.reduceMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _vibrate());
      return;
    }
    _drawing.duration = context.motion.slow;
    unawaited(
      _drawing.forward().whenComplete(() {
        if (mounted) _vibrate();
      }),
    );
  }

  void _vibrate() => unawaited(HapticFeedback.mediumImpact());

  @override
  void dispose() {
    _drawing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      key: PendingApprovalsKeys.allCaughtUp,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The confetti spreads around the phrase, behind it.
            const Positioned(
              left: -AppSpacing.s48,
              right: -AppSpacing.s48,
              top: -AppSpacing.s48,
              bottom: -AppSpacing.s48 * 2,
              // The screen vibrates once on its own, when the count or the check ends (REQ-080, REQ-084).
              child: CelebrationBurst(particlesKey: CelebrationBurstKeys.particles, haptic: null),
            ),
            Semantics(
              liveRegion: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Same length as the drawing that triggers the vibration.
                  SuccessCheck(duration: context.motion.slow),
                  const SizedBox(width: AppSpacing.s16),
                  Flexible(
                    child: Text(
                      S.allCaughtUp, // ui-lint: ignore UI017 text fixed by REQ-084
                      style: context.text.headlineSmall?.copyWith(color: colors.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
