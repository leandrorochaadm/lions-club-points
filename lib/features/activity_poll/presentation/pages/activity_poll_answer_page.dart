import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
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
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: ActivityPollAnswerKeys.page,
    title: S.activityPollTitle,
    body: AsyncView(
      value: ref.watch(memberActivitiesProvider),
      onRetry: () => ref.invalidate(memberActivitiesProvider),
      data: _content,
    ),
  );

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
    return ListView(
      padding: const EdgeInsets.all(AppTheme.space16),
      children: [
        StaggeredEntrance(
          index: 0,
          enabled: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(activity.name, key: ActivityPollAnswerKeys.activityName, style: context.text.titleLarge),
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
        StaggeredEntrance(
          index: 1,
          enabled: true,
          child: Container(
            key: ActivityPollAnswerKeys.deadline,
            padding: const EdgeInsets.all(AppTheme.space16),
            decoration: BoxDecoration(color: context.colors.primaryContainer, borderRadius: AppRadius.all),
            child: Row(
              children: [
                Icon(AppIcons.clock.regular, color: context.colors.onPrimaryContainer),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: Text(
                    S.pollAnswerUntil(poll.deadlineLabel(timeZone)),
                    style: context.text.titleMedium?.copyWith(color: context.colors.onPrimaryContainer),
                  ),
                ),
              ],
            ),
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
                onSubmit: ({required choices, guestCount}) => ref.read(answerActivityPollProvider)(
                  activity: activity,
                  poll: poll,
                  choices: choices,
                  guestCount: guestCount,
                  now: ref.read(nowProvider),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
