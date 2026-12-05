import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_tab_bar.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/member_activity_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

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
                ? const StaggeredEntrance(
                    index: 0,
                    enabled: true,
                    child: EmptyView(
                      key: MemberActivitiesKeys.empty,
                      icon: Icons.event_busy_outlined,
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

class _MemberActivityList extends StatefulWidget {
  const _MemberActivityList({required this.items});

  final List<MemberActivity> items;

  @override
  State<_MemberActivityList> createState() => _MemberActivityListState();
}

class _MemberActivityListState extends State<_MemberActivityList> {
  /// Rows recreated by scrolling after the first frame must not enter again.
  bool _firstLoad = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstLoad = false);
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    key: MemberActivitiesKeys.list,
    padding: const EdgeInsets.all(AppTheme.space16),
    itemCount: widget.items.length,
    itemBuilder: (context, index) {
      final item = widget.items[index];
      return StaggeredEntrance(
        key: ValueKey(item.activity.id),
        index: index,
        enabled: _firstLoad,
        // REQ-091
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.space12),
          child: MemberActivityCard(item: item),
        ),
      );
    },
  );
}
