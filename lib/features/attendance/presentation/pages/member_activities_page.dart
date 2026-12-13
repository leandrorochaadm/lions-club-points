import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_tab_bar.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/member_activity_card.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppListView, AppSpacing, StaggeredEntrance;

/// Activities of the signed-in member's club. The member only marks their own attendance in them.
// REQ-018
class MemberActivitiesPage extends ConsumerWidget {
  const MemberActivitiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: MemberActivitiesKeys.page,
    title: S.memberActivitiesTitle,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // REQ-088
        const AttendanceTabBar(selected: AttendanceTab.mark),
        Expanded(
          child: AsyncView(
            value: ref.watch(memberActivitiesProvider),
            onRetry: () => ref.invalidate(memberActivitiesProvider),
            data: (items) => items.isEmpty
                ? StaggeredEntrance(
                    index: 0,
                    enabled: true,
                    child: EmptyView(
                      key: MemberActivitiesKeys.empty,
                      icon: AppIcons.calendar.regular,
                      title: S.noOpenActivities,
                    ),
                  )
                : _MemberActivityList(items: items),
          ),
        ),
      ],
    ),
  );
}

class _MemberActivityList extends StatelessWidget {
  const _MemberActivityList({required this.items});

  final List<MemberActivity> items;

  @override
  Widget build(BuildContext context) => AppListView.builder(
    key: MemberActivitiesKeys.list,
    padding: const EdgeInsets.all(AppSpacing.s16),
    itemCount: items.length,
    itemBuilder: (context, index) {
      final item = items[index];
      // REQ-091
      return Padding(
        key: ValueKey(item.activity.id),
        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
        child: MemberActivityCard(item: item),
      );
    },
  );
}
