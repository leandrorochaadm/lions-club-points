import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_deadline_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_form.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/member_activity_date_label.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppRadius, StaggeredEntrance, ThemeContext;

/// Poll of one activity, as the signed-in member sees it.
// REQ-052
class ActivityPollAnswerPage extends ConsumerWidget {
  const ActivityPollAnswerPage({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(memberActivitiesProvider);
    return AppScaffold(
      key: ActivityPollAnswerKeys.page,
      title: S.activityPollTitle,
      body: AsyncView(
        // REQ-052: once loaded, the page stays while the list is loaded again after an answer, even if that fails,
        // so the form and the sent message are not lost
        value: activities.hasValue ? AsyncData(activities.requireValue) : activities,
        onRetry: () => ref.invalidate(memberActivitiesProvider),
        data: _content,
      ),
    );
  }

  // REQ-052: only an activity of the member list that has a poll opens
  Widget _content(List<MemberActivity> items) {
    for (final item in items) {
      if (item.activity.id != activityId) continue;
      if (item.poll case final poll?) return _PollContent(item: item, poll: poll);
    }
    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: EmptyView(key: ActivityPollAnswerKeys.notFound, icon: AppIcons.calendar.regular, title: S.pollNotFound),
    );
  }
}

class _PollContent extends ConsumerWidget {
  const _PollContent({required this.item, required this.poll});

  final MemberActivity item;
  final ActivityPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = item.activity;
    final timeZone = ref.watch(memberTimeZoneProvider).value ?? ClubTimeZone.saoPaulo;
    // REQ-066: a canceled activity takes no answer, even before the deadline, and its notice replaces the closed one
    final isCanceled = activity.isCanceled;
    // REQ-063
    final isOpen = !isCanceled && poll.isOpenAt(ref.watch(nowProvider));
    return ListView(
      padding: const EdgeInsets.all(AppTheme.space16),
      children: [
        StaggeredEntrance(
          index: 0,
          enabled: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCanceled ? S.canceledActivityTitle(activity.name) : activity.name, // REQ-066
                key: ActivityPollAnswerKeys.activityName,
                style: context.text.titleLarge,
              ),
              const SizedBox(height: AppTheme.space4),
              Text(
                '${memberActivityDateLabel(activity)} · ${activity.typeName}',
                key: ActivityPollAnswerKeys.activityDates,
                style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.space16),
        AnimatedSwitcher(
          duration: context.duration((motion) => motion.fast),
          layoutBuilder: (current, previous) =>
              Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          child: isCanceled
              // REQ-066
              ? StaggeredEntrance(
                  index: 1,
                  enabled: true,
                  child: _DeadlineBanner(
                    key: ActivityPollAnswerKeys.canceled,
                    icon: AppIcons.cancelled.regular,
                    message: S.pollActivityCanceled,
                    background: context.colors.errorContainer,
                    foreground: context.colors.onErrorContainer,
                  ),
                )
              : isOpen
              ? _OpenPoll(
                  activity: activity,
                  deadlineText: S.pollAnswerUntil(poll.deadlineLabel(timeZone)),
                  onSubmit: ({required choices, guestCount}) => ref.read(answerActivityPollProvider)(
                    activity: activity,
                    poll: poll,
                    choices: choices,
                    guestCount: guestCount,
                    // REQ-063: the time of sending; it also redraws the page as closed after the deadline
                    now: ref.refresh(nowProvider),
                  ),
                  onAnswered: () {
                    // REQ-063
                    showDone(context, S.pollAnswerSent(poll.deadlineLabel(timeZone)));
                    // REQ-090: the banner of the list shows the poll as answered
                    ref.invalidate(memberActivitiesProvider);
                  },
                )
              // REQ-063
              : StaggeredEntrance(
                  index: 1,
                  enabled: true,
                  child: _DeadlineBanner(
                    key: ActivityPollAnswerKeys.closed,
                    icon: AppIcons.lock.regular,
                    message: S.pollClosed,
                    background: context.colors.surfaceContainerHighest,
                    foreground: context.colors.onSurfaceVariant,
                  ),
                ),
        ),
      ],
    );
  }
}

/// The deadline and the answer form, while the poll takes answers.
class _OpenPoll extends ConsumerWidget {
  const _OpenPoll({
    required this.activity,
    required this.deadlineText,
    required this.onSubmit,
    required this.onAnswered,
  });

  final Activity activity;
  final String deadlineText;
  final PollAnswerSubmit onSubmit;
  final VoidCallback onAnswered;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StaggeredEntrance(
        index: 1,
        enabled: true,
        child: _DeadlineBanner(
          key: ActivityPollAnswerKeys.deadline,
          icon: AppIcons.clock.regular,
          message: deadlineText,
          background: context.colors.primaryContainer,
          foreground: context.colors.onPrimaryContainer,
        ),
      ),
      const SizedBox(height: AppTheme.space16),
      StaggeredEntrance(
        index: 2,
        enabled: true,
        child: KeyedSubtree(
          key: ActivityPollAnswerKeys.responseError,
          child: AsyncView(
            value: ref.watch(myPollResponseProvider(activity.id)),
            onRetry: () => ref.invalidate(myPollResponseProvider(activity.id)),
            loading: const ListSkeleton(rows: 2, shrinkWrap: true),
            // REQ-062: the form opens with the saved answer of the member
            data: (response) => PollAnswerForm(
              key: ActivityPollAnswerKeys.form,
              activity: activity,
              initial: response,
              onSubmit: onSubmit,
              onAnswered: onAnswered,
            ),
          ),
        ),
      ),
    ],
  );
}

class _DeadlineBanner extends StatelessWidget {
  const _DeadlineBanner({
    super.key,
    required this.icon,
    required this.message,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String message;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.space16),
    decoration: BoxDecoration(color: background, borderRadius: AppRadius.all),
    child: Row(
      children: [
        Icon(icon, color: foreground),
        const SizedBox(width: AppTheme.space8),
        Expanded(
          child: Text(message, style: context.text.titleMedium?.copyWith(color: foreground)),
        ),
      ],
    ),
  );
}
