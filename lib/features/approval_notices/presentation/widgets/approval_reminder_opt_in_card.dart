import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder_device_policy.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/reminder_subscription_error_label.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

const IconData _reminderIcon =
    Icons.notifications_active_outlined; // ui-lint: ignore UI029 no AppIcons in locked tekton_core
const IconData _alertIcon = Icons.error_outline; // ui-lint: ignore UI029 no AppIcons in locked tekton_core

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
  bool _isBusy = false;
  bool _isDone = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Decided only once: the device does not change while the screen is open.
    _device = ref.read(deviceEnvironmentProvider);
    _canEnable = ApprovalReminderDevicePolicy.canEnable(device: _device.kind, isStandalone: _device.isStandalone);
  }

  Future<void> _enable() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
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
        case Failed(:final failure):
          setState(() => _error = failure.message);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A device that cannot receive the reminder never asks the repository.
    final isOff = _canEnable && !_isDone && _isReminderOff(ref.watch(approvalRemindersEnabledProvider));
    final duration = context.duration((motion) => motion.fast);
    final content = isOff ? _card(context, duration) : const SizedBox(width: double.infinity);
    // With reduce motion the duration is zero, and `AnimatedSize` fails during layout with a zero duration.
    if (duration == Duration.zero) return content;

    return AnimatedSize(duration: duration, alignment: Alignment.topCenter, child: content);
  }

  // Loading and error hide the card.
  bool _isReminderOff(AsyncValue<bool> enabled) => switch (enabled) {
    AsyncData(value: false) => true,
    _ => false,
  };

  Widget _card(BuildContext context, Duration duration) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textColor = colors.onSurface;
    final error = _error;

    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.screenPadding, AppTheme.space8, AppTheme.screenPadding, 0),
        child: Semantics(
          container: true,
          // dart format off
          child: Card( // ui-lint: ignore UI028 no AppCard in locked tekton_core
          // dart format on
            key: ApprovalNoticesKeys.reminderOptInCard,
            margin: EdgeInsets.zero,
            color: colors.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(_reminderIcon, color: colors.primary),
                      const SizedBox(width: AppTheme.space12),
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
                  const SizedBox(height: AppTheme.space8),
                  Text(S.reminderOptInBody, style: theme.textTheme.bodyMedium?.copyWith(color: textColor)),
                  AnimatedSwitcher(
                    duration: duration,
                    child: error == null ? const SizedBox(width: double.infinity) : _errorMessage(theme, error),
                  ),
                  const SizedBox(height: AppTheme.space12),
                  // dart format off
                  FilledButton( // ui-lint: ignore UI028 keeps the app button theme
                  // dart format on
                    key: ApprovalNoticesKeys.reminderOptInButton,
                    // dart format off
                    style: FilledButton.styleFrom( // ui-lint: ignore UI028 keeps the app button theme
                    // dart format on
                      minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                    ),
                    onPressed: _isBusy ? null : _enable,
                    child: AnimatedSwitcher(
                      duration: duration,
                      child: _isBusy
                          ? const SizedBox.square(
                              dimension: AppTheme.space16,
                              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                            )
                          : const Text(S.reminderOptInButton, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorMessage(ThemeData theme, String message) {
    final color = theme.colorScheme.error;

    return Padding(
      key: ValueKey(message),
      padding: const EdgeInsets.only(top: AppTheme.space8),
      child: Semantics(
        key: ApprovalNoticesKeys.reminderOptInError,
        liveRegion: true,
        child: Row(
          children: [
            Icon(_alertIcon, color: color),
            const SizedBox(width: AppTheme.space8),
            Expanded(
              child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
