import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_undo_error_label.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// Undoes one attendance from "Minhas presenças", staying locked while the request is being sent.
// REQ-030
class MyAttendanceUndoButton extends ConsumerStatefulWidget {
  const MyAttendanceUndoButton({super.key, required this.attendance});

  final Attendance attendance;

  @override
  ConsumerState<MyAttendanceUndoButton> createState() => _MyAttendanceUndoButtonState();
}

class _MyAttendanceUndoButtonState extends ConsumerState<MyAttendanceUndoButton> {
  bool _undoing = false;

  // REQ-030
  // REQ-023: the use case only deletes a pending attendance
  Future<void> _undo() async {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _undoing = true);
    try {
      final result = await ref.read(undoAttendanceProvider)(widget.attendance);
      if (!mounted) return;
      switch (result) {
        case Success(value: null):
          _reload();
        case Success(value: final error?):
          showProblem(context, error.label);
          _reload();
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _undoing = false);
    }
  }

  /// Every filter of "Minhas presenças" and the activity list show the attendance, so all of them are read again.
  void _reload() {
    ref.invalidate(myAttendancesProvider);
    ref.invalidate(memberActivitiesProvider);
  }

  @override
  Widget build(BuildContext context) => TextButton(
    key: MyAttendancesKeys.undoButton(widget.attendance.id),
    onPressed: _undoing ? null : _undo,
    child: AnimatedSwitcher(
      duration: context.duration((motion) => motion.fast),
      child: Text(
        _undoing ? S.undoingAttendance : S.undoAttendance,
        key: ValueKey(_undoing),
        textAlign: TextAlign.center,
      ),
    ),
  );
}
