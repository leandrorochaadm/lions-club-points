import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_whatsapp_tile.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, ThemeContext;

/// The signed-in member deletes their own access or signs out.
// REQ-033
class MyAccessPage extends ConsumerStatefulWidget {
  const MyAccessPage({super.key});

  @override
  ConsumerState<MyAccessPage> createState() => _MyAccessPageState();
}

class _MyAccessPageState extends ConsumerState<MyAccessPage> {
  static const double _iconSize = 64;

  bool _deleting = false;

  // REQ-033: the access is deleted only after the member confirms.
  Future<void> _delete() async {
    if (_deleting) return;
    final confirmed = await confirmAction(
      context,
      title: S.deleteMyAccessConfirmTitle,
      message: S.deleteMyAccessConfirmMessage,
      confirmLabel: S.deleteMyAccessConfirm,
      destructive: true,
    );
    if (!confirmed || !mounted || _deleting) return;

    setState(() => _deleting = true);
    try {
      final result = await ref.read(deleteMyMemberAccessProvider)();
      if (!mounted) return;

      switch (result) {
        case Success():
          // REQ-033: without an access there is no session to keep.
          await signOutAndGoHome(context, ref);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  // REQ-033: signing out keeps the access.
  Future<void> _signOut() => signOutAndGoHome(context, ref);

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      key: MyAccessKeys.page,
      title: S.myAccessTitle,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        children: [
          StaggeredEntrance(
            index: 0,
            enabled: true,
            child: Icon(Icons.manage_accounts_outlined, size: _iconSize, color: context.colors.primary),
          ),
          const SizedBox(height: AppTheme.space16),
          StaggeredEntrance(
            index: 1,
            enabled: true,
            child: Text(S.myAccessHint, textAlign: TextAlign.center, style: context.text.bodyLarge),
          ),
          // REQ-041: the member sees their own WhatsApp.
          StaggeredEntrance(
            index: 2,
            enabled: true,
            child: KeyedSubtree(
              key: MyAccessKeys.whatsApp,
              child: MemberWhatsAppTile(whatsApp: ref.watch(myMemberAccessProvider).value?.whatsApp),
            ),
          ),
          const SizedBox(height: AppTheme.space32),
          StaggeredEntrance(
            index: 3,
            enabled: true,
            child: FilledButton.icon(
              key: MyAccessKeys.delete,
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.error,
                foregroundColor: context.colors.onError,
              ),
              onPressed: _deleting ? null : _delete,
              icon: const Icon(Icons.delete_outline),
              label: AnimatedSwitcher(
                duration: context.duration((motion) => motion.fast),
                child: Text(
                  _deleting ? S.deletingMyAccess : S.deleteMyAccess,
                  key: ValueKey(_deleting),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space12),
          StaggeredEntrance(
            index: 4,
            enabled: true,
            child: OutlinedButton.icon(
              key: MyAccessKeys.signOut,
              onPressed: _deleting ? null : _signOut,
              icon: const Icon(Icons.logout),
              label: const Text(S.signOut),
            ),
          ),
        ],
      ),
    );
  }
}
