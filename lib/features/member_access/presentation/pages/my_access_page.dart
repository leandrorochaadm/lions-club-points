import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_whatsapp_tile.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppIcons, AppSpacing, StaggeredEntrance, ThemeContext, ValueSwitcher;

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
  bool _deleted = false;
  bool _awaitingDialog = false;

  // REQ-033: the access is deleted only after the member confirms, confirmed by holding the button.
  Future<void> _delete() async {
    if (_deleting) return;
    _awaitingDialog = true;
    await confirmAction(
      context,
      title: S.deleteMyAccessConfirmTitle,
      message: S.deleteMyAccessConfirmMessage,
      confirmLabel: S.deleteMyAccessConfirm,
      holdLabel: S.holdToDeleteMyAccess,
      destructive: true,
      onConfirm: _runDelete,
      doneLabel: S.deletedMyAccess,
    );
    _awaitingDialog = false;
    // REQ-033: without an access there is no session to keep.
    if (_deleted && mounted) await signOutAndGoHome(context, ref);
  }

  // REQ-033: runs inside the confirmation dialog; throwing keeps it open to try again.
  Future<void> _runDelete() async {
    setState(() => _deleting = true);
    try {
      final result = await ref.read(deleteMyMemberAccessProvider)();
      switch (result) {
        case Success():
          _deleted = true;
          // The dialog was already closed, so nobody else will leave the page.
          if (!_awaitingDialog && mounted) await signOutAndGoHome(context, ref);
        case Failed(:final failure):
          if (mounted) showProblem(context, failure.message);
          throw const _DeleteFailed();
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
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          StaggeredEntrance(
            index: 0,
            enabled: true,
            child: Icon(AppIcons.userSettings.regular, size: _iconSize, color: context.colors.primary),
          ),
          const SizedBox(height: AppSpacing.s16),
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
          const SizedBox(height: AppSpacing.s32),
          StaggeredEntrance(
            index: 3,
            enabled: true,
            child: ValueSwitcher(
              valueKey: _deleting,
              child: AppButton(
                key: MyAccessKeys.delete,
                label: _deleting ? S.deletingMyAccess : S.deleteMyAccess,
                variant: AppButtonVariant.danger,
                leadingIcon: AppIcons.userRemove.regular,
                expand: true,
                // A block body returns no Future, so the button does not spin behind the dialog.
                onPressed: _deleting
                    ? null
                    : () {
                        unawaited(_delete());
                      },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          StaggeredEntrance(
            index: 4,
            enabled: true,
            child: AppButton(
              key: MyAccessKeys.signOut,
              label: S.signOut,
              variant: AppButtonVariant.outline,
              leadingIcon: AppIcons.logout.regular,
              expand: true,
              onPressed: _deleting ? null : _signOut,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the confirmation dialog open after a failed deletion.
class _DeleteFailed implements Exception {
  const _DeleteFailed();
}
