import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppRadius, StaggeredEntrance, ThemeContext;

/// Answers to the poll of one activity, as the board sees them.
// REQ-067
class ActivityPollResultPage extends ConsumerWidget {
  const ActivityPollResultPage({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: ActivityPollResultKeys.page,
    title: S.pollResultTitle,
    body: AsyncView(
      value: ref.watch(pollResultProvider(activityId)),
      onRetry: () => ref.invalidate(pollResultProvider(activityId)),
      data: (result) => _ResultContent(result: result),
    ),
  );
}

class _ResultContent extends StatelessWidget {
  const _ResultContent({required this.result});

  final PollResult result;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppTheme.space16),
    children: [
      // REQ-067: one total for the whole event, never a count per day
      StaggeredEntrance(
        index: 0,
        enabled: true,
        child: _TotalBanner(total: result.totalPeople),
      ),
      for (final (index, day) in result.days.indexed) ...[
        const SizedBox(height: AppTheme.space16),
        StaggeredEntrance(
          index: index + 1,
          enabled: true,
          child: _DaySection(result: result, day: day),
        ),
      ],
    ],
  );
}

class _TotalBanner extends StatelessWidget {
  const _TotalBanner({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTheme.space16),
    decoration: BoxDecoration(color: context.colors.primaryContainer, borderRadius: AppRadius.all),
    child: Row(
      children: [
        Icon(AppIcons.users.regular, color: context.colors.onPrimaryContainer),
        const SizedBox(width: AppTheme.space12),
        Expanded(
          child: Text(
            S.pollTotalPeople(total),
            key: ActivityPollResultKeys.total,
            style: context.text.headlineSmall?.copyWith(color: context.colors.onPrimaryContainer),
          ),
        ),
      ],
    ),
  );
}

/// Who goes and who does not go on one day, in alphabetical order (REQ-067).
class _DaySection extends StatelessWidget {
  const _DaySection({required this.result, required this.day});

  final PollResult result;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final going = result.goingOn(day);
    final notGoing = result.notGoingOn(day);
    final muted = context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      key: ActivityPollResultKeys.day(day),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(Fmt.dayMonth(day), style: context.text.titleMedium),
        const SizedBox(height: AppTheme.space8),
        if (going.isEmpty && notGoing.isEmpty) Text(S.pollDayNoAnswers, style: muted),
        for (final entry in going)
          _MemberLine(
            icon: AppIcons.check.regular,
            color: context.colors.primary,
            text: S.pollMemberGoing(entry.fullName),
            style: context.text.bodyLarge,
          ),
        for (final entry in notGoing)
          _MemberLine(
            icon: AppIcons.close.regular,
            color: context.colors.onSurfaceVariant,
            text: S.pollMemberNotGoing(entry.fullName),
            style: muted,
          ),
      ],
    );
  }
}

class _MemberLine extends StatelessWidget {
  const _MemberLine({required this.icon, required this.color, required this.text, required this.style});

  final IconData icon;
  final Color color;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTheme.space4),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: AppTheme.space8),
        Expanded(child: Text(text, style: style)),
      ],
    ),
  );
}
