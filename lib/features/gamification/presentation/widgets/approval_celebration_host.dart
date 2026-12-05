import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/approval_celebration_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/approval_celebration.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

/// Lives around every screen of the app and shows the [ApprovalCelebration] when the signed-in member has new
/// approved attendances: checks when the app opens, when the member signs in and when the app comes back from the
/// background. Only one check runs at a time; the board (no member access) and signed-out people are never checked.
// REQ-080
class ApprovalCelebrationHost extends ConsumerStatefulWidget {
  const ApprovalCelebrationHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ApprovalCelebrationHost> createState() => _ApprovalCelebrationHostState();
}

class _ApprovalCelebrationHostState extends ConsumerState<ApprovalCelebrationHost> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onResume: _check);
  bool _checking = false;

  /// Points of the celebration on the screen, or null when there is none.
  int? _points;

  /// Changes for each new celebration, so a new one plays from the start.
  int _shownCount = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking || !mounted || !ref.read(isSignedInProvider)) return;
    _checking = true;
    final access = ref.listenManual(myMemberAccessProvider.future, (_, _) {});
    try {
      final member = await access.read();
      if (member == null || !mounted) return;
      final result = await ref.read(checkApprovalCelebrationProvider).call(member.memberId);
      if (!mounted) return;
      if (result case Success(:final value) when value > 0) {
        setState(() {
          _points = value;
          _shownCount++;
        });
      }
    } on Object {
      // The celebration is a bonus: a failed check is simply tried again on the next return to the app.
    } finally {
      access.close();
      _checking = false;
    }
  }

  void _hide() => setState(() => _points = null);

  @override
  Widget build(BuildContext context) {
    ref.listen(isSignedInProvider, (previous, signedIn) {
      if (signedIn && previous != true) unawaited(_check());
    });
    final points = _points;
    return Stack(
      children: [
        widget.child,
        if (points != null) ApprovalCelebration(key: ValueKey(_shownCount), points: points, onDismissed: _hide),
      ],
    );
  }
}
