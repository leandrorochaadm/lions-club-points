import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/activity_poll_keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';
import 'package:lions_club_points/features/activity_poll/presentation/member_poll_status_label.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppIcons,
        AppRadius,
        AppSizes,
        AppSpacing,
        AppTone,
        AppToneContext,
        LivePulse,
        PressScale,
        ThemeContext,
        ValueSwitcher;

/// Wide banner with the situation of the poll on the card of an activity; tapping it opens the poll. Icon, color and
/// sentence tell the situation together.
///
/// [MemberPollStatus.canceled] is not drawn here: the list shows the "Cancelado" mark in place of the banner.
// REQ-090
class PollStatusBanner extends StatelessWidget {
  const PollStatusBanner({super.key, required this.status, required this.deadlineLabel, required this.onTap})
    : assert(status != MemberPollStatus.canceled, 'A canceled poll shows the canceled mark instead of the banner');

  final MemberPollStatus status;

  /// Deadline of the poll, already on the clock of the club; shown only while the answer is missing.
  final String deadlineLabel;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: SizedBox(
          key: PollStatusBannerKeys.banner,
          width: double.infinity,
          // Springs and vibrates on touch.
          child: PressScale(
            onTap: onTap,
            child: ValueSwitcher(
              valueKey: status,
              child: _BannerSurface(status: status, deadlineLabel: deadlineLabel),
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerSurface extends StatelessWidget {
  const _BannerSurface({required this.status, required this.deadlineLabel});

  final MemberPollStatus status;
  final String deadlineLabel;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (status) {
      MemberPollStatus.notAnswered => (AppIcons.warning.regular, AppTone.warning),
      MemberPollStatus.answered => (AppIcons.success.regular, AppTone.success),
      // Canceled never gets here, see the assert of the banner.
      MemberPollStatus.closed || MemberPollStatus.canceled => (AppIcons.lock.regular, AppTone.neutral),
    };
    final colors = context.tone(tone);
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(AppRadius.small)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(
            children: [
              Icon(icon, color: colors.accent),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Pulses while the member still has to act.
                        if (status == MemberPollStatus.notAnswered) ...[
                          LivePulse(color: colors.accent),
                          const SizedBox(width: AppSpacing.s8),
                        ],
                        Flexible(
                          child: Text(
                            status.label,
                            key: PollStatusBannerKeys.label,
                            style: context.text.titleSmall?.copyWith(color: colors.onContainer),
                          ),
                        ),
                      ],
                    ),
                    if (status == MemberPollStatus.notAnswered)
                      Text(
                        S.pollAnswerUntil(deadlineLabel),
                        key: PollStatusBannerKeys.deadline,
                        style: context.text.bodyLarge?.copyWith(color: colors.onContainer),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Icon(AppIcons.chevronRight.regular, color: colors.onContainer),
            ],
          ),
        ),
      ),
    );
  }
}
