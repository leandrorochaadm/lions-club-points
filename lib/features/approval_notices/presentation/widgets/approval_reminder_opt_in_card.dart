import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder_device_policy.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/reminder_subscription_error_label.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppCard, AppIcons, AppSpacing, StaggeredEntrance, ThemeContext, ValueSwitcher;

/// Home screen card that turns on the pending approvals reminder in this phone.
// REQ-039
class ApprovalReminderOptInCard extends ConsumerStatefulWidget {
  const ApprovalReminderOptInCard({super.key});

  @override
  ConsumerState<ApprovalReminderOptInCard> createState() => _ApprovalReminderOptInCardState();
}

class _ApprovalReminderOptInCardState extends ConsumerState<ApprovalReminderOptInCard> {
  late final DeviceEnvironment _device;
  late final bool _canEnable;
  bool _isDone = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Decided only once: the device does not change while the screen is open.
    _device = ref.read(deviceEnvironmentProvider);
    _canEnable = ApprovalReminderDevicePolicy.canEnable(device: _device.kind, isStandalone: _device.isStandalone);
  }

  // A failure throws, so the button shakes; the message stays on the card.
  Future<void> _enable() async {
    setState(() => _error = null);
    final result = await ref.read(enableApprovalRemindersProvider)(
      device: _device.kind,
      isStandalone: _device.isStandalone,
    );
    if (!mounted) return;
    switch (result) {
      case Success(value: null):
        setState(() => _isDone = true);
        showDone(context, S.reminderOptInDone);
      case Success(value: final error?):
        setState(() => _error = error.label);
        throw const _ReminderNotEnabled();
      case Failed(:final failure):
        setState(() => _error = failure.message);
        throw const _ReminderNotEnabled();
    }
  }

  void _onEnableError(Object error, StackTrace stack) {
    if (error is _ReminderNotEnabled) return;
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
  }

  @override
  Widget build(BuildContext context) {
    // A device that cannot receive the reminder never asks the repository.
    final isOff = _canEnable && !_isDone && _isReminderOff(ref.watch(approvalRemindersEnabledProvider));
    final duration = context.duration((motion) => motion.fast);
    final content = isOff ? _card(context) : const SizedBox(width: double.infinity);
    // With reduce motion the duration is zero, and `AnimatedSize` fails during layout with a zero duration.
    if (duration == Duration.zero) return content;

    return AnimatedSize(duration: duration, alignment: Alignment.topCenter, child: content);
  }

  // Loading and error hide the card.
  bool _isReminderOff(AsyncValue<bool> enabled) => switch (enabled) {
    AsyncData(value: false) => true,
    _ => false,
  };

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textColor = colors.onSurface;
    final error = _error;

    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
        child: Semantics(
          container: true,
          child: AppCard(
            key: ApprovalNoticesKeys.reminderOptInCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(AppIcons.bellRinging.regular, color: colors.primary),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          S.reminderOptInTitle,
                          style: theme.textTheme.titleSmall?.copyWith(color: textColor),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                Text(S.reminderOptInBody, style: theme.textTheme.bodyMedium?.copyWith(color: textColor)),
                ValueSwitcher(
                  valueKey: error,
                  child: error == null ? const SizedBox(width: double.infinity) : _errorMessage(theme, error),
                ),
                const SizedBox(height: AppSpacing.s12),
                AppButton(
                  key: ApprovalNoticesKeys.reminderOptInButton,
                  label: S.reminderOptInButton,
                  expand: true,
                  onError: _onEnableError,
                  onPressed: _enable,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorMessage(ThemeData theme, String message) {
    final color = theme.colorScheme.error;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Semantics(
        key: ApprovalNoticesKeys.reminderOptInError,
        liveRegion: true,
        child: Row(
          children: [
            Icon(AppIcons.error.regular, color: color),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

final class _ReminderNotEnabled implements Exception {
  const _ReminderNotEnabled();
}
