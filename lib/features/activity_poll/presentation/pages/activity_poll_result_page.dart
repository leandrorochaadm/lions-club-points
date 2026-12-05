import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/phone_call.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonSize, AppButtonVariant, AppIcons, AppRadius, StaggeredEntrance, ThemeContext;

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
      const SizedBox(height: AppTheme.space24),
      StaggeredEntrance(
        index: result.days.length + 1,
        enabled: true,
        child: _NoResponseSection(result: result),
      ),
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

/// Who has not answered yet, in alphabetical order, with call and WhatsApp when the member has an Access.
// REQ-068
class _NoResponseSection extends StatelessWidget {
  const _NoResponseSection({required this.result});

  final PollResult result;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(S.pollNoResponse, style: context.text.titleMedium),
      const SizedBox(height: AppTheme.space8),
      if (result.allResponded)
        Row(
          key: ActivityPollResultKeys.allResponded,
          children: [
            Icon(AppIcons.check.regular, color: context.colors.primary),
            const SizedBox(width: AppTheme.space8),
            Expanded(
              child: Text(S.pollAllResponded, style: context.text.bodyLarge?.copyWith(color: context.colors.primary)),
            ),
          ],
        )
      else
        for (final entry in result.withoutResponse) _NoResponseLine(entry: entry),
    ],
  );
}

class _NoResponseLine extends ConsumerWidget {
  const _NoResponseLine({required this.entry});

  final PollResultEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final whatsApp = entry.whatsApp;
    return Padding(
      key: ActivityPollResultKeys.noResponse(entry.memberId),
      padding: const EdgeInsets.symmetric(vertical: AppTheme.space4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppTheme.space8,
        runSpacing: AppTheme.space4,
        children: [
          Text(entry.fullName, style: context.text.bodyLarge),
          // REQ-068: without an Access there is no number to call, so only the name shows
          if (whatsApp != null) ...[
            AppButton(
              key: ActivityPollResultKeys.call(entry.memberId),
              label: S.callMember,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              onPressed: () => _open(context, ref, PhoneCall.uriFor(whatsApp), S.pollCallFailed),
            ),
            AppButton(
              key: ActivityPollResultKeys.whatsApp(entry.memberId),
              label: S.whatsApp,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              onPressed: () => _open(context, ref, WhatsAppChat.uriFor(whatsApp), S.pollWhatsAppFailed),
            ),
          ],
        ],
      ),
    );
  }

  /// Opens [url] outside the app; a plain warning when nothing could open it.
  Future<void> _open(BuildContext context, WidgetRef ref, Uri url, String failureMessage) async {
    bool opened;
    try {
      opened = await ref.read(urlOpenerProvider)(url);
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showDone(context, failureMessage);
  }
}
