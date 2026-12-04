import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

/// Activities of the signed-in member's club. Read only: the member neither creates nor changes them.
// REQ-018
class MemberActivitiesPage extends ConsumerWidget {
  const MemberActivitiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: MemberActivitiesKeys.page,
    title: S.memberActivitiesTitle,
    body: AsyncView(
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
  Widget build(BuildContext context) => ListView.separated(
    key: MemberActivitiesKeys.list,
    padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
    itemCount: widget.items.length,
    separatorBuilder: (_, _) => const Divider(),
    itemBuilder: (context, index) {
      final item = widget.items[index];
      return StaggeredEntrance(
        key: ValueKey(item.activity.id),
        index: index,
        enabled: _firstLoad,
        child: _MemberActivityTile(item: item),
      );
    },
  );
}

class _MemberActivityTile extends StatelessWidget {
  const _MemberActivityTile({required this.item});

  final MemberActivity item;

  @override
  Widget build(BuildContext context) {
    final activity = item.activity;
    return ListTile(
      key: MemberActivitiesKeys.tile(activity.id),
      title: Text(activity.name),
      subtitle: Text('${_dateLabel(activity)} · ${activity.typeName}'),
    );
  }
}

// REQ-018: a single-day activity shows one date; a longer one shows the range.
String _dateLabel(Activity activity) => activity.days.length <= 1
    ? Fmt.dayMonth(activity.startDate)
    : S.activityDateRange(Fmt.dayMonth(activity.startDate), Fmt.dayMonth(activity.endDate));
