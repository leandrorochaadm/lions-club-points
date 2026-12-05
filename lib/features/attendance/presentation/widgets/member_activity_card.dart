import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_deadline_label.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_mark_error_label.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_undo_error_label.dart';
import 'package:lions_club_points/features/attendance/presentation/member_activity_date_label.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/weekday_label.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/pending_wait_notice.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, AppCard, AppIcons, ThemeContext;

/// Card of one activity in the member's list: name, date line, poll part and one action per day.
// REQ-091
class MemberActivityCard extends StatelessWidget {
  const MemberActivityCard({super.key, required this.item});

  final MemberActivity item;

  @override
  Widget build(BuildContext context) {
    final activity = item.activity;
    return AppCard(
      key: MemberActivitiesKeys.card(activity.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // dart format off
          ListTile( // ui-lint: ignore UI028 protected tests read this ListTile
          // dart format on
            key: MemberActivitiesKeys.tile(activity.id),
            contentPadding: EdgeInsets.zero,
            title: Text(activity.name, style: context.text.titleMedium),
            subtitle: _DateLine(activity: activity),
          ),
          // REQ-066: a canceled activity shows the mark in place of the deadline and the answer button
          if (item.poll != null && activity.isCanceled)
            _CanceledBadge(activityId: activity.id)
          // REQ-052
          else if (item.poll case final poll?)
            _PollPrompt(activityId: activity.id, poll: poll),
          // REQ-021
          for (final (index, day) in activity.days.indexed) ...[
            if (index > 0) const SizedBox(height: AppTheme.space8),
            _AttendanceDayRow(item: item, day: day, showDate: activity.days.length > 1),
          ],
        ],
      ),
    );
  }
}

/// "Sábado, 20/12 · Social". A longer activity leaves the weekday to each of its day rows.
// REQ-091
class _DateLine extends StatelessWidget {
  const _DateLine({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      key: MemberActivitiesKeys.dateLine(activity.id),
      spacing: AppTheme.space4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (activity.days.length <= 1)
          Text(S.weekdayLead(weekdayLabel(activity.startDate)), style: context.text.titleSmall),
        Text('${memberActivityDateLabel(activity)} · ${activity.typeName}'),
      ],
    ),
  );
}

/// Mark of a canceled activity with poll, which takes no answer.
// REQ-066
class _CanceledBadge extends StatelessWidget {
  const _CanceledBadge({required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        key: MemberActivitiesKeys.canceledBadge(activityId),
        decoration: BoxDecoration(
          color: context.colors.errorContainer,
          borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space8, vertical: AppTheme.space4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.cancelled.regular,
                size: context.text.labelLarge?.fontSize,
                color: context.colors.onErrorContainer,
              ),
              const SizedBox(width: AppTheme.space4),
              Flexible(
                child: Text(
                  S.memberActivityCanceled,
                  style: context.text.labelLarge?.copyWith(color: context.colors.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Deadline of the poll of an activity, with the way to answer it.
// REQ-052
class _PollPrompt extends ConsumerWidget {
  const _PollPrompt({required this.activityId, required this.poll});

  final String activityId;
  final ActivityPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeZone = ref.watch(memberTimeZoneProvider).value ?? ClubTimeZone.saoPaulo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
      // Wraps instead of overflowing with a large system font.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppTheme.space16,
        runSpacing: AppTheme.space8,
        children: [
          Row(
            key: MemberActivitiesKeys.pollDeadline(activityId),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.clock.regular, color: context.colors.primary),
              const SizedBox(width: AppTheme.space8),
              Flexible(
                child: Text(
                  S.pollAnswerUntil(poll.deadlineLabel(timeZone)),
                  style: context.text.titleSmall?.copyWith(color: context.colors.primary),
                ),
              ),
            ],
          ),
          AppButton(
            key: MemberActivitiesKeys.answerPollButton(activityId),
            label: S.answerPoll,
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go(Routes.toMemberActivityPoll(activityId)),
          ),
        ],
      ),
    );
  }
}

/// One day of an activity, with its own state and action.
// REQ-021: each day opens on its own date and all of them close together
class _AttendanceDayRow extends StatelessWidget {
  const _AttendanceDayRow({required this.item, required this.day, required this.showDate});

  final MemberActivity item;
  final DateTime day;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final dayStyle = context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      key: MemberActivitiesKeys.day(item.activity.id, day),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // REQ-091
        if (showDate)
          Wrap(
            spacing: AppTheme.space4,
            children: [
              Text(S.weekdayLead(weekdayLabel(day)), style: dayStyle),
              Text(Fmt.dayMonth(day), style: dayStyle),
            ],
          ),
        // Keyed by day so the sending state never moves to another day.
        _AttendanceAction(key: ValueKey(day), item: item, day: day),
      ],
    );
  }
}

/// The member's action on one day of an activity: the opening notice before the day, the mark button once it has
/// come, or the status of the
/// attendance, with the undo button while pending and the notice when rejected.
class _AttendanceAction extends ConsumerStatefulWidget {
  const _AttendanceAction({super.key, required this.item, required this.day});

  final MemberActivity item;
  final DateTime day;

  @override
  ConsumerState<_AttendanceAction> createState() => _AttendanceActionState();
}

class _AttendanceActionState extends ConsumerState<_AttendanceAction> {
  bool _marking = false;
  bool _undoing = false;

  // REQ-022
  Future<void> _mark() async {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _marking = true);
    try {
      final today = ref.read(memberTodayProvider).requireValue;
      final result = await ref.read(markAttendanceProvider)(activity: widget.item, day: widget.day, today: today);
      if (!mounted) return;
      switch (result) {
        case Success(value: null):
          ref.invalidate(memberActivitiesProvider);
        case Success(value: final error?):
          showDone(context, error.label);
          ref.invalidate(memberActivitiesProvider);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  // REQ-023
  Future<void> _undo(Attendance attendance) async {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _undoing = true);
    try {
      final result = await ref.read(undoAttendanceProvider)(attendance);
      if (!mounted) return;
      switch (result) {
        case Success(value: null):
          ref.invalidate(memberActivitiesProvider);
        case Success(value: final error?):
          showDone(context, error.label);
          ref.invalidate(memberActivitiesProvider);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _undoing = false);
    }
  }

  // REQ-022
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.duration((motion) => motion.medium),
    layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final activityId = widget.item.activity.id;
    final attendance = widget.item.attendanceOn(widget.day);
    if (attendance == null) {
      // REQ-019: nothing to mark before the activity day, nor while the club day is unknown
      // REQ-020: nor after the deadline
      final today = ref.watch(memberTodayProvider).value;
      final activity = widget.item.activity;
      if (today == null || activity.isSelfCheckInDeadlinePassedOn(today)) {
        return const SizedBox.shrink(key: ValueKey(false));
      }
      // REQ-091, REQ-019: says why there is no button yet
      if (!activity.isSelfCheckInOpenOn(widget.day, today)) {
        return KeyedSubtree(
          key: const ValueKey('closed'),
          child: _OpensOnDayNotice(key: MemberActivitiesKeys.opensOnDayNotice(activityId, widget.day)),
        );
      }
      // REQ-091: as wide as the card
      return SizedBox(
        key: const ValueKey(true),
        width: double.infinity,
        // dart format off
        child: FilledButton( // ui-lint: ignore UI028 protected tests read this FilledButton
        // dart format on
          key: MemberActivitiesKeys.markButton(activityId, widget.day),
          onPressed: _marking ? null : _mark,
          child: AnimatedSwitcher(
            duration: context.duration((motion) => motion.fast),
            child: Text(
              _marking ? S.markingAttendance : S.markAttendance,
              key: ValueKey(_marking),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    // Keyed by status so a status change fades, while the keys below stay the same for the day.
    return KeyedSubtree(key: ValueKey(attendance.status), child: _statusContent(context, attendance));
  }

  // REQ-026: each day with an attendance shows its status
  Widget _statusContent(BuildContext context, Attendance attendance) {
    final activityId = widget.item.activity.id;
    final badge = AttendanceStatusBadge(status: attendance.status);
    return switch (attendance.status) {
      AttendanceStatus.pending => Align(
        key: MemberActivitiesKeys.status(activityId, widget.day),
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Wraps instead of overflowing with a large system font.
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.space8,
              children: [
                badge,
                // REQ-023: only a pending attendance may be undone
                if (attendance.canBeUndone)
                  // dart format off
                  TextButton( // ui-lint: ignore UI028 protected tests read this TextButton
                  // dart format on
                    key: MemberActivitiesKeys.undoButton(activityId, widget.day),
                    onPressed: _undoing ? null : () => _undo(attendance),
                    child: AnimatedSwitcher(
                      duration: context.duration((motion) => motion.fast),
                      child: Text(
                        _undoing ? S.undoingAttendance : S.undoAttendance,
                        key: ValueKey(_undoing),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            // REQ-086: a long wait for the approval shows a notice and the way to talk to the board
            Padding(
              padding: const EdgeInsets.only(top: AppTheme.space8),
              child: PendingWaitNotice(attendance: attendance, activityName: widget.item.activity.name),
            ),
          ],
        ),
      ),
      AttendanceStatus.approved => Align(
        key: MemberActivitiesKeys.status(activityId, widget.day),
        alignment: Alignment.centerRight,
        child: badge,
      ),
      // REQ-025: a rejected day shows the notice in place of the button
      AttendanceStatus.rejected => Column(
        key: MemberActivitiesKeys.status(activityId, widget.day),
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          const SizedBox(height: AppTheme.space4),
          Align(
            key: MemberActivitiesKeys.rejectedNotice(activityId, widget.day),
            alignment: Alignment.centerRight,
            child: Text(
              S.attendanceRejectedNotice,
              textAlign: TextAlign.end,
              style: context.text.bodyMedium?.copyWith(color: context.colors.error),
            ),
          ),
        ],
      ),
      // A canceled day offers neither a button nor a status.
      AttendanceStatus.canceled => const SizedBox.shrink(),
    };
  }
}

/// Why a day not reached yet has no button.
// REQ-091
class _OpensOnDayNotice extends StatelessWidget {
  const _OpensOnDayNotice({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
    child: Row(
      children: [
        Icon(AppIcons.clock.regular, color: context.colors.onSurfaceVariant),
        const SizedBox(width: AppTheme.space8),
        Flexible(
          child: Text(
            S.attendanceOpensOnActivityDay,
            style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}
