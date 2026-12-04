import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/build_access_link_message.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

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
          await copyToClipboard(context, message, successMessage: S.accessLinkCopied);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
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
      child: OutlinedButton(
        key: AdminKeys.issueAccessLinkButton(widget.role.value),
        onPressed: _phase == _Phase.idle ? _issue : null,
        child: AnimatedSwitcher(
          duration: context.duration((motion) => motion.fast),
          child: Row(
            key: ValueKey(issuing),
            mainAxisSize: MainAxisSize.min,
            children: [
              if (issuing)
                const SizedBox.square(
                  dimension: AppTheme.space16,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                )
              else
                const Icon(Icons.add_link),
              const SizedBox(width: AppTheme.space8),
              Flexible(child: Text(issuing ? S.issuingAccessLink : S.issueAccessLink, textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}
