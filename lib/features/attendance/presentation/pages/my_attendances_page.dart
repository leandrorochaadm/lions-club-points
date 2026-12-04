import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// Every attendance of the signed-in member, newest first, one page at a time.
// REQ-027
class MyAttendancesPage extends ConsumerWidget {
  const MyAttendancesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: MyAttendancesKeys.page,
    title: S.myAttendancesTitle,
    body: AsyncView(
      value: ref.watch(myAttendancesProvider),
      onRetry: () => ref.invalidate(myAttendancesProvider),
      data: (page) => page.items.isEmpty
          ? const StaggeredEntrance(
              index: 0,
              enabled: true,
              child: EmptyView(
                key: MyAttendancesKeys.empty,
                icon: Icons.event_note_outlined,
                title: S.noAttendancesYet,
              ),
            )
          // Keyed by the page object so the list starts over when the provider reloads.
          : _MyAttendanceList(key: ObjectKey(page), firstPage: page),
    ),
  );
}

const ValueKey<String> _seeMoreRowKey = ValueKey('my-attendances-see-more-row');

class _MyAttendanceList extends ConsumerStatefulWidget {
  const _MyAttendanceList({super.key, required this.firstPage});

  final AttendancePage firstPage;

  @override
  ConsumerState<_MyAttendanceList> createState() => _MyAttendanceListState();
}

class _MyAttendanceListState extends ConsumerState<_MyAttendanceList> {
  late final List<Attendance> _items = [...widget.firstPage.items];
  late bool _hasMore = widget.firstPage.hasMore;
  bool _loadingMore = false;

  /// Rows recreated by scrolling after the first frame must not enter again.
  bool _firstLoad = true;

  /// Index of the first row of the last appended page; null until a page is appended.
  int? _appendedFrom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstLoad = false);
  }

  // REQ-027
  Future<void> _loadMore() async {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _loadingMore = true);
    try {
      final result = await ref.read(listMyAttendancesProvider)(offset: _items.length);
      if (!mounted) return;
      switch (result) {
        case Success(value: final page):
          setState(() {
            _appendedFrom = _items.length;
            _items.addAll(page.items);
            _hasMore = page.hasMore;
          });
          // Only the frame that appends the page animates it.
          WidgetsBinding.instance.addPostFrameCallback((_) => _appendedFrom = null);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView.separated(
    key: MyAttendancesKeys.list,
    padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
    // REQ-027: one extra row for "see more" while there are other pages
    itemCount: _items.length + (_hasMore ? 1 : 0),
    separatorBuilder: (_, _) => const Divider(),
    // Keeps the "see more" row alive when it moves down, so its label still cross-fades after a page is appended.
    findItemIndexCallback: (key) => key == _seeMoreRowKey && _hasMore ? _items.length : null,
    itemBuilder: (context, index) {
      if (index == _items.length) return _seeMoreRow(context);
      final attendance = _items[index];
      final appendedFrom = _appendedFrom;
      final appended = appendedFrom != null && index >= appendedFrom;
      return StaggeredEntrance(
        key: ValueKey(attendance.id),
        index: appended ? index - appendedFrom : index,
        enabled: _firstLoad || appended,
        child: _MyAttendanceTile(attendance: attendance),
      );
    },
  );

  Widget _seeMoreRow(BuildContext context) => Padding(
    key: _seeMoreRowKey,
    padding: const EdgeInsets.all(AppTheme.space16),
    child: Center(
      child: OutlinedButton(
        key: MyAttendancesKeys.seeMore,
        onPressed: _loadingMore ? null : _loadMore,
        child: AnimatedSwitcher(
          duration: context.duration((motion) => motion.fast),
          child: Text(
            _loadingMore ? S.loadingMore : S.seeMore,
            key: ValueKey(_loadingMore),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}

class _MyAttendanceTile extends StatelessWidget {
  const _MyAttendanceTile({required this.attendance});

  final Attendance attendance;

  @override
  Widget build(BuildContext context) => ListTile(
    key: MyAttendancesKeys.item(attendance.id),
    title: Text(attendance.activityName ?? ''),
    trailing: AttendanceStatusBadge(status: attendance.status),
  );
}
