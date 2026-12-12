import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/install_guide_policy.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppCard, AppIcons, AppSpacing, StaggeredEntrance, ThemeContext;

const List<String> _steps = [S.installGuideStep1, S.installGuideStep2, S.installGuideStep3];

/// Home screen card that teaches how to add the app to the iPhone home screen. It shows once per device.
// REQ-040
class IphoneInstallGuideCard extends ConsumerStatefulWidget {
  const IphoneInstallGuideCard({super.key});

  @override
  ConsumerState<IphoneInstallGuideCard> createState() => _IphoneInstallGuideCardState();
}

class _IphoneInstallGuideCardState extends ConsumerState<IphoneInstallGuideCard> {
  late bool _isVisible;

  @override
  void initState() {
    super.initState();
    // Decided only once: evaluating again on rebuild would hide the guide as soon as it is marked as seen.
    final device = ref.read(deviceEnvironmentProvider);
    _isVisible = InstallGuidePolicy.shouldShow(
      device: device.kind,
      isStandalone: device.isStandalone,
      alreadySeen: device.installGuideSeen,
    );
    if (_isVisible) {
      // REQ-040: showing it counts as seen, even without a tap on the button.
      WidgetsBinding.instance.addPostFrameCallback((_) => device.markInstallGuideSeen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = context.duration((motion) => motion.fast);
    final content = _isVisible ? _card(context) : const SizedBox(width: double.infinity);
    // With reduce motion the duration is zero, and `AnimatedSize` fails during layout with a zero duration.
    if (duration == Duration.zero) return content;

    // The size animation makes the content below slide up, instead of jumping, when the guide closes.
    return AnimatedSize(duration: duration, alignment: Alignment.topCenter, child: content);
  }

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textColor = colors.onSurface;

    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
        child: Semantics(
          container: true,
          child: AppCard(
            key: ApprovalNoticesKeys.installGuideCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.shareIos.regular, color: colors.primary),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(S.installGuideTitle, style: theme.textTheme.titleSmall?.copyWith(color: textColor)),
                      ),
                    ),
                  ],
                ),
                for (final step in _steps) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Text(step, style: theme.textTheme.bodyMedium?.copyWith(color: textColor)),
                ],
                const SizedBox(height: AppSpacing.s8),
                Text(S.installGuideWhy, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  key: ApprovalNoticesKeys.installGuideDismiss,
                  label: S.understood,
                  variant: AppButtonVariant.outline,
                  expand: true,
                  onPressed: () => setState(() => _isVisible = false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
