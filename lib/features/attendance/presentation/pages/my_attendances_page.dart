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
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter_label.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/my_attendance_tile.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_tab_bar.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/my_attendance_undo_button.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/pending_wait_notice.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// Every attendance of the signed-in member, newest first, one page at a time.
// REQ-027
// REQ-028
// REQ-029
class MyAttendancesPage extends ConsumerStatefulWidget {
  const MyAttendancesPage({super.key});

  @override
  ConsumerState<MyAttendancesPage> createState() => _MyAttendancesPageState();
}

class _MyAttendancesPageState extends ConsumerState<MyAttendancesPage> {
  AttendanceFilter _filter = AttendanceFilter.all;

  // REQ-028
  void _choose(AttendanceFilter filter) {
    if (filter == _filter) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _filter = filter);
  }

  @override
  Widget build(BuildContext context) {
    final provider = myAttendancesProvider(status: _filter.status);
    return AppScaffold(
      key: MyAttendancesKeys.page,
      title: S.myAttendancesTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // REQ-088
          const AttendanceTabBar(selected: AttendanceTab.mine),
          _FilterBar(selected: _filter, onSelected: _choose),
          Expanded(
            child: AnimatedSwitcher(
              duration: context.duration((motion) => motion.medium),
              child: KeyedSubtree(
                key: ValueKey(_filter),
                child: AsyncView(
                  value: ref.watch(provider),
                  onRetry: () => ref.invalidate(provider),
                  // REQ-030: undoing the last item fades the list into the empty notice.
                  data: (page) => AnimatedSwitcher(
                    duration: context.duration((motion) => motion.medium),
                    child: KeyedSubtree(
                      key: ValueKey(page.items.isEmpty),
                      child: page.items.isEmpty
                          ? _emptyView()
                          // Keyed by the page object so the list starts over when the provider reloads.
                          : _MyAttendanceList(key: ObjectKey(page), firstPage: page, status: _filter.status),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // REQ-027
  // REQ-028
  Widget _emptyView() => StaggeredEntrance(
    index: 0,
    enabled: true,
    child: _filter == AttendanceFilter.all
        ? const EmptyView(key: MyAttendancesKeys.empty, icon: Icons.event_note_outlined, title: S.noAttendancesYet)
        : const EmptyView(
            key: MyAttendancesKeys.emptyInFilter,
            icon: Icons.filter_alt_off_outlined,
            title: S.noAttendancesInFilter,
          ),
  );
}

// REQ-028
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.selected, required this.onSelected});

  final AttendanceFilter selected;
  final ValueChanged<AttendanceFilter> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: MyAttendancesKeys.filterBar,
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
    child: Row(
      spacing: AppTheme.space8,
      children: [
        for (final filter in AttendanceFilter.values)
          ChoiceChip(
            key: MyAttendancesKeys.filter(filter),
            label: Text(filter.label),
            selected: filter == selected,
            onSelected: (_) => onSelected(filter),
          ),
      ],
    ),
  );
}

const ValueKey<String> _seeMoreRowKey = ValueKey('my-attendances-see-more-row');

class _MyAttendanceList extends ConsumerStatefulWidget {
  const _MyAttendanceList({super.key, required this.firstPage, required this.status});

  final AttendancePage firstPage;
  final AttendanceStatus? status;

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
      final result = await ref.read(listMyAttendancesProvider)(offset: _items.length, status: widget.status);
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MyAttendanceTile(attendance: attendance),
            // REQ-086: a long wait for the approval shows a notice and the way to talk to the board.
            // Outside the tile, whose semantics would hide the button from a screen reader.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
              child: PendingWaitNotice(attendance: attendance, activityName: attendance.activityName ?? ''),
            ),
            // REQ-030: only a pending attendance gets the undo button
            if (attendance.canBeUndone)
              Padding(
                padding: const EdgeInsets.only(right: AppTheme.screenPadding, bottom: AppTheme.space8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: MyAttendanceUndoButton(attendance: attendance),
                ),
              ),
          ],
        ),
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
