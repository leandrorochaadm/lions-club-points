import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/whatsapp_share.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/build_access_link_message.dart';
import 'package:lions_club_points/features/access_link/presentation/access_link_revoke_error_label.dart';
import 'package:lions_club_points/features/access_link/presentation/access_removal_error_label.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/access_link/presentation/widgets/access_link_card.dart';
import 'package:lions_club_points/features/access_link/presentation/widgets/access_link_history_section.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// The board issues the access link of one member, then copies or sends it.
class AccessLinkPage extends ConsumerStatefulWidget {
  const AccessLinkPage({required this.memberId, super.key});

  final String memberId;

  @override
  ConsumerState<AccessLinkPage> createState() => _AccessLinkPageState();
}

class _AccessLinkPageState extends ConsumerState<AccessLinkPage> {
  bool _issuing = false;
  bool _revoking = false;
  String? _removingLinkId;
  IssuedAccessLink? _issued;

  // REQ-047: the board issues an active access link for the member.
  Future<void> _issue() async {
    if (_issuing || _removingLinkId != null) return;
    setState(() => _issuing = true);
    try {
      final result = await ref.read(issueAccessLinkProvider)(widget.memberId);
      if (!mounted) return;

      switch (result) {
        case Success(:final value):
          setState(() => _issued = value);
          ref.invalidate(accessLinkHistoryProvider(widget.memberId));
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _issuing = false);
    }
  }

  // REQ-049: the board cancels the active link.
  Future<void> _revoke(AccessLink link) async {
    if (_revoking || _issuing || _removingLinkId != null) return;
    setState(() => _revoking = true);
    try {
      final result = await ref.read(revokeAccessLinkProvider)(link, ref.read(nowProvider));
      if (!mounted) return;

      switch (result) {
        case Success(:final value):
          setState(() => _issued = null);
          ref.invalidate(accessLinkHistoryProvider(widget.memberId));
          showDone(context, value?.label ?? S.accessLinkRevoked);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  // REQ-050: the board removes the access created by a used link.
  Future<void> _removeAccess(AccessLinkHistoryEntry entry) async {
    if (_removingLinkId != null || _issuing || _revoking) return;
    final confirmed = await confirmAction(
      context,
      title: S.removeAccessConfirmTitle,
      message: S.removeAccessConfirmMessage(Fmt.phone(entry.link.usedWhatsApp!)),
      confirmLabel: S.removeAccess,
      destructive: true,
    );
    if (!confirmed || !mounted || _removingLinkId != null || _issuing || _revoking) return;

    setState(() => _removingLinkId = entry.link.id);
    try {
      final result = await ref.read(removeMemberAccessProvider)(entry);
      if (!mounted) return;

      switch (result) {
        case Success(:final value):
          showDone(context, value?.label ?? S.accessRemoved);
          ref.invalidate(accessLinkHistoryProvider(widget.memberId));
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _removingLinkId = null);
    }
  }

  Future<void> _copy(String message) => copyToClipboard(context, message, successMessage: S.accessLinkCopied);

  Future<void> _send(String message) async {
    var opened = false;
    try {
      opened = await ref.read(urlOpenerProvider)(WhatsAppShare.uriFor(message));
    } on Object {
      // A refusal to open is the same to the user as a false answer, handled below.
      opened = false;
    }
    if (!opened && mounted) showDone(context, S.accessLinkSendFailed);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: S.accessLinkTitle,
      body: AsyncView<Club>(
        value: ref.watch(currentClubProvider),
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) => AsyncView<List<Member>>(
          value: ref.watch(clubMembersProvider(club.id)),
          onRetry: () => ref.invalidate(clubMembersProvider(club.id)),
          data: (members) => _buildMember(club, members.where((member) => member.id == widget.memberId).firstOrNull),
        ),
      ),
    );
  }

  Widget _buildMember(Club club, Member? member) {
    if (member == null) {
      return const EmptyView(
        key: AccessLinkKeys.memberNotFound,
        icon: Icons.person_off,
        title: S.accessLinkMemberNotFound,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      children: [
        StaggeredEntrance(
          index: 0,
          enabled: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(member.fullName, key: AccessLinkKeys.memberName, style: context.text.titleLarge),
              const SizedBox(height: AppTheme.space4),
              Text(club.name, key: AccessLinkKeys.clubName, style: context.text.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: AppTheme.space24),
        StaggeredEntrance(
          index: 1,
          enabled: true,
          child: ElevatedButton.icon(
            key: AccessLinkKeys.issueButton,
            onPressed: _issuing || _revoking || _removingLinkId != null ? null : _issue,
            icon: const Icon(Icons.add_link),
            label: AnimatedSwitcher(
              duration: context.duration((motion) => motion.fast),
              child: Text(
                _issuing ? S.issuingAccessLink : S.issueAccessLink,
                key: ValueKey(_issuing),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppTheme.space16),
        _buildCard(club, member),
        _buildHistory(),
      ],
    );
  }

  Widget _buildCard(Club club, Member member) {
    final issued = _issued;
    Widget card = const SizedBox.shrink();
    if (issued != null) {
      final link = Routes.toAccessLink(AppConfig.publicHost, issued.token);
      final message = const BuildAccessLinkMessage()(memberName: member.fullName, clubName: club.name, link: link);
      card = AccessLinkCard(
        key: ValueKey(issued.link.id),
        link: link,
        expiresAt: issued.link.expiresAt,
        onCopy: () => _copy(message),
        onSend: () => _send(message),
        // REQ-049
        onRevoke: issued.link.canRevokeAt(ref.watch(nowProvider)) ? () => _revoke(issued.link) : null,
        revoking: _revoking,
        busy: _removingLinkId != null,
      );
    }

    return AnimatedSwitcher(
      duration: context.duration((motion) => motion.medium),
      switchInCurve: context.motion.enter,
      // Keeps the card at the top while the old and the new one cross.
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
      child: card,
    );
  }

  // REQ-050: the previous links of the member, without the one shown in the card.
  Widget _buildHistory() => switch (ref.watch(accessLinkHistoryProvider(widget.memberId))) {
    AsyncValue(isLoading: false, hasError: true) => Column(
      key: AccessLinkKeys.historyFailed,
      children: [
        const SizedBox(height: AppTheme.space24),
        // Fixed text: the failure message may already be on the screen.
        Text(S.accessLinkHistoryFailed, textAlign: TextAlign.center, style: context.text.bodyMedium),
        TextButton(
          key: AccessLinkKeys.historyRetry,
          onPressed: () => ref.invalidate(accessLinkHistoryProvider(widget.memberId)),
          child: const Text(S.tryAgain),
        ),
      ],
    ),
    AsyncValue(:final value?) => AccessLinkHistorySection(
      entries: value.where((entry) => entry.link.id != _issued?.link.id).toList(),
      now: ref.watch(nowProvider),
      removingLinkId: _removingLinkId,
      onRemoveAccess: _removeAccess,
    ),
    _ => const SizedBox.shrink(),
  };
}
