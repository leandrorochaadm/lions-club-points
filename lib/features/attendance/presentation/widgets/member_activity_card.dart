import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_deadline_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_status_banner.dart';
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
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppCard,
        AppIcons,
        AppListTile,
        AppRadius,
        AppSpacing,
        ThemeContext,
        ValueSwitcher;

/// Card of one activity in the member's list: name, date line, poll situation and one action per day.
// REQ-091
class MemberActivityCard extends StatelessWidget {
  const MemberActivityCard({super.key, required this.item});

  final MemberActivity item;

  @override
  Widget build(BuildContext context) {
    final activity = item.activity;
    return AppCard(
      key: MemberActivitiesKeys.card(activity.id),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppListTile(key: MemberActivitiesKeys.tile(activity.id), title: activity.name, subtitle: _dateLine(activity)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // REQ-052
                if (item.poll case final poll?) _PollSituation(item: item, poll: poll),
                // REQ-021
                for (final (index, day) in activity.days.indexed) ...[
                  if (index > 0) const SizedBox(height: AppSpacing.s8),
                  _AttendanceDayRow(item: item, day: day, showDate: activity.days.length > 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "Sábado, 20/12 · Social". A longer activity leaves the weekday to each of its day rows.
  // REQ-091
  String _dateLine(Activity activity) {
    final line = '${memberActivityDateLabel(activity)} · ${activity.typeName}';
    if (activity.days.length > 1) return line;
    return '${S.weekdayLead(weekdayLabel(activity.startDate))} $line';
  }
}

/// Mark of a canceled activity with poll, which takes no answer.
// REQ-066
class _CanceledBadge extends StatelessWidget {
  const _CanceledBadge({required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        key: MemberActivitiesKeys.canceledBadge(activityId),
        decoration: BoxDecoration(
          color: context.colors.errorContainer,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.cancelled.regular,
                size: context.text.labelLarge?.fontSize,
                color: context.colors.onErrorContainer,
              ),
              const SizedBox(width: AppSpacing.s4),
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

/// Situation of the poll of an activity for the member: the banner that opens it, or the canceled mark.
// REQ-052
// REQ-090
class _PollSituation extends ConsumerWidget {
  const _PollSituation({required this.item, required this.poll});

  final MemberActivity item;
  final ActivityPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityId = item.activity.id;
    final status = item.pollStatusAt(ref.watch(nowProvider))!; // never null with a poll
    // REQ-066: a canceled activity shows the mark in place of the banner
    if (status == MemberPollStatus.canceled) return _CanceledBadge(activityId: activityId);
    final timeZone = ref.watch(memberTimeZoneProvider).value ?? ClubTimeZone.saoPaulo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: PollStatusBanner(
        key: MemberActivitiesKeys.answerPollButton(activityId),
        status: status,
        deadlineLabel: poll.deadlineLabel(timeZone),
        onTap: () => context.go(Routes.toMemberActivityPoll(activityId)),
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
            spacing: AppSpacing.s4,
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

/// What the action of a day shows while it has no attendance.
enum _DayAction { none, opensOnDay, mark }

/// The mark was not registered and the member was already told: the button shakes instead of showing the check.
final class _MarkRefused implements Exception {
  const _MarkRefused();
}

class _AttendanceActionState extends ConsumerState<_AttendanceAction> {
  bool _marking = false;
  bool _undoing = false;

  /// Keeps the mark button on screen until its check has been seen, even with the attendance already read back.
  bool _celebrating = false;

  // REQ-022
  Future<void> _mark() async {
    setState(() => _marking = true);
    try {
      final today = ref.read(memberTodayProvider).requireValue;
      final result = await ref.read(markAttendanceProvider)(activity: widget.item, day: widget.day, today: today);
      if (!mounted) return;
      switch (result) {
        case Success(value: null):
          setState(() => _celebrating = true);
          ref.invalidate(memberActivitiesProvider);
        case Success(value: final error?):
          showProblem(context, error.label);
          ref.invalidate(memberActivitiesProvider);
          throw const _MarkRefused();
        case Failed(:final failure):
          showProblem(context, failure.message);
          throw const _MarkRefused();
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  void _onMarkError(Object error, StackTrace stack) {
    if (error is _MarkRefused) return;
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
  }

  void _endCelebration() {
    if (mounted) setState(() => _celebrating = false);
  }

  // REQ-023
  Future<void> _undo(Attendance attendance) async {
    setState(() => _undoing = true);
    try {
      final result = await ref.read(undoAttendanceProvider)(attendance);
      if (!mounted) return;
      switch (result) {
        case Success(value: null):
          ref.invalidate(memberActivitiesProvider);
        case Success(value: final error?):
          showProblem(context, error.label);
          ref.invalidate(memberActivitiesProvider);
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _undoing = false);
    }
  }

  // REQ-022
  @override
  Widget build(BuildContext context) {
    final (contentKey, content) = _content(context);
    return ValueSwitcher(valueKey: contentKey, child: content);
  }

  /// The content and what identifies it, so only a change of situation is animated.
  (Object, Widget) _content(BuildContext context) {
    final activityId = widget.item.activity.id;
    final attendance = widget.item.attendanceOn(widget.day);
    if (_celebrating) return (_DayAction.mark, _markButton(activityId));
    if (attendance != null) return (attendance.status, _statusContent(context, attendance));
    // REQ-019: nothing to mark before the activity day, nor while the club day is unknown
    // REQ-020: nor after the deadline
    final today = ref.watch(memberTodayProvider).value;
    final activity = widget.item.activity;
    if (today == null || activity.isSelfCheckInDeadlinePassedOn(today)) {
      return (_DayAction.none, const SizedBox.shrink());
    }
    // REQ-091, REQ-019: says why there is no button yet
    if (!activity.isSelfCheckInOpenOn(widget.day, today)) {
      return (
        _DayAction.opensOnDay,
        _OpensOnDayNotice(key: MemberActivitiesKeys.opensOnDayNotice(activityId, widget.day)),
      );
    }
    return (_DayAction.mark, _markButton(activityId));
  }

  // REQ-091: as wide as the card
  Widget _markButton(String activityId) => SizedBox(
    width: double.infinity,
    child: AppButton(
      key: MemberActivitiesKeys.markButton(activityId, widget.day),
      label: _marking ? S.markingAttendance : S.markAttendance,
      expand: true,
      showSuccess: true,
      successLabel: S.attendanceMarked,
      onPressed: _mark,
      onError: _onMarkError,
      onSuccessDone: _endCelebration,
    ),
  );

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
              spacing: AppSpacing.s8,
              children: [
                badge,
                // REQ-023: only a pending attendance may be undone
                if (attendance.canBeUndone)
                  AppButton(
                    key: MemberActivitiesKeys.undoButton(activityId, widget.day),
                    variant: AppButtonVariant.text,
                    label: _undoing ? S.undoingAttendance : S.undoAttendance,
                    onPressed: () => _undo(attendance),
                  ),
              ],
            ),
            // REQ-086: a long wait for the approval shows a notice and the way to talk to the board
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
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
          const SizedBox(height: AppSpacing.s4),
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
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
    child: Row(
      children: [
        Icon(AppIcons.clock.regular, color: context.colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.s8),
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
