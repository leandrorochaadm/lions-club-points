import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/build_access_link_message.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, AppIcons, StaggeredEntrance;

/// What the button is doing: it stays locked outside [idle], and only [issuing] shows progress.
enum _Phase { idle, issuing, copying }

/// Issues the access link of a board member and copies the message ready to send.
class AdminAccessLinkButton extends ConsumerStatefulWidget {
  const AdminAccessLinkButton({
    required this.clubId,
    required this.role,
    required this.memberId,
    required this.memberName,
    required this.clubName,
    super.key,
  });

  final String clubId;
  final ClubRole role;
  final String memberId;
  final String memberName;
  final String clubName;

  @override
  ConsumerState<AdminAccessLinkButton> createState() => _AdminAccessLinkButtonState();
}

class _AdminAccessLinkButtonState extends ConsumerState<AdminAccessLinkButton> {
  _Phase _phase = _Phase.idle;

  // REQ-072
  Future<void> _issue() async {
    if (_phase != _Phase.idle) return;
    setState(() => _phase = _Phase.issuing);
    try {
      final result = await ref.read(adminIssueAccessLinkProvider)(clubId: widget.clubId, memberId: widget.memberId);
      if (!mounted) return;

      switch (result) {
        case Success(:final value):
          final message = const BuildAccessLinkMessage()(
            memberName: widget.memberName,
            clubName: widget.clubName,
            link: Routes.toAccessLink(AppConfig.publicHost, value.token),
          );
          // The link is already issued: the progress ends here, even if the clipboard takes long to answer.
          setState(() => _phase = _Phase.copying);
          unawaited(_copy(message));
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      // While copying, `_copy` is the one that unlocks the button.
      if (mounted && _phase == _Phase.issuing) setState(() => _phase = _Phase.idle);
    }
  }

  Future<void> _copy(String message) async {
    try {
      await copyToClipboard(context, message, successMessage: S.accessLinkCopied);
    } finally {
      if (mounted) setState(() => _phase = _Phase.idle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issuing = _phase == _Phase.issuing;

    return StaggeredEntrance(
      index: 0,
      enabled: true,
      child: AppButton(
        key: AdminKeys.issueAccessLinkButton(widget.role.value),
        label: issuing ? S.issuingAccessLink : S.issueAccessLink,
        variant: AppButtonVariant.outline,
        leadingIcon: AppIcons.link.regular,
        expand: true,
        onPressed: _phase == _Phase.idle ? _issue : null,
      ),
    );
  }
}
