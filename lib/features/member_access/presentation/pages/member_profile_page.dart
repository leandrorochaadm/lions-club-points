import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppCard, AppIcons, StaggeredEntrance, ThemeContext;

/// Profile tab of the member: "Meu acesso", "Sair" and the version of the app.
// REQ-089
class MemberProfilePage extends ConsumerStatefulWidget {
  const MemberProfilePage({super.key});

  @override
  ConsumerState<MemberProfilePage> createState() => _MemberProfilePageState();
}

class _MemberProfilePageState extends ConsumerState<MemberProfilePage> {
  static const double _itemMinHeight = 64.0;

  bool _signingOut = false;

  // REQ-089: signing out keeps the access, as in REQ-033.
  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await signOutAndGoHome(context, ref);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      key: MemberProfileKeys.page,
      title: S.memberProfileTitle,
      showBack: false,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        children: [
          StaggeredEntrance(
            index: 0,
            enabled: true,
            child: AppCard(
              key: MemberProfileKeys.myAccess,
              onTap: () => context.push(Routes.myAccess),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _itemMinHeight),
                child: Row(
                  children: [
                    Icon(AppIcons.userSettings.regular, color: context.colors.primary),
                    const SizedBox(width: AppTheme.space16),
                    Expanded(child: Text(S.myAccessTitle, style: context.text.titleMedium)),
                    Icon(AppIcons.chevronRight.regular),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space32),
          StaggeredEntrance(
            index: 1,
            enabled: true,
            child: SizedBox(
              width: double.infinity,
              // AppButton hides its label while busy, and "Saindo..." must stay readable.
              // dart format off
              child: OutlinedButton.icon( // ui-lint: ignore UI028 AppButton hides the label while busy
              // dart format on
                key: MemberProfileKeys.signOut,
                onPressed: _signingOut ? null : _signOut,
                icon: Icon(AppIcons.logout.regular),
                label: AnimatedSwitcher(
                  duration: context.duration((motion) => motion.fast),
                  child: Text(
                    _signingOut ? S.signingOut : S.signOut,
                    key: ValueKey(_signingOut),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space32),
          StaggeredEntrance(
            index: 2,
            enabled: true,
            child: SelectableText(
              memberVersionText(version: AppConfig.appVersion, sha: AppConfig.commitSha),
              key: MemberProfileKeys.version,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
