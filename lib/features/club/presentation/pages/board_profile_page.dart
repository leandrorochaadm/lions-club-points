import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppCard, AppIconPair, AppIcons, StaggeredEntrance, ThemeContext;

/// Profile tab of the board: the club settings, "Sair" and the version of the app.
// REQ-106
class BoardProfilePage extends ConsumerStatefulWidget {
  const BoardProfilePage({super.key});

  @override
  ConsumerState<BoardProfilePage> createState() => _BoardProfilePageState();
}

class _BoardProfilePageState extends ConsumerState<BoardProfilePage> {
  bool _signingOut = false;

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
      key: BoardProfileKeys.page,
      title: S.boardProfileTitle,
      showBack: false,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        children: [
          // REQ-106: `push`, so the back arrow of each screen returns to the profile.
          StaggeredEntrance(
            index: 0,
            enabled: true,
            child: _ProfileItem(
              key: BoardProfileKeys.activityTypes,
              icon: AppIcons.tag,
              label: S.activityTypesTitle,
              onTap: () => context.push(Routes.activityTypes),
            ),
          ),
          const SizedBox(height: AppTheme.space12),
          StaggeredEntrance(
            index: 1,
            enabled: true,
            child: _ProfileItem(
              key: BoardProfileKeys.accesses,
              icon: AppIcons.key,
              label: S.accessTitle,
              onTap: () => context.push(Routes.accesses),
            ),
          ),
          const SizedBox(height: AppTheme.space12),
          StaggeredEntrance(
            index: 2,
            enabled: true,
            child: _ProfileItem(
              key: BoardProfileKeys.closeYear,
              icon: AppIcons.lock,
              label: S.closeYear,
              onTap: () => context.push(Routes.closeYear),
            ),
          ),
          const SizedBox(height: AppTheme.space32),
          StaggeredEntrance(
            index: 3,
            enabled: true,
            child: SizedBox(
              width: double.infinity,
              // AppButton hides its label while busy, and "Saindo..." must stay readable.
              // dart format off
              child: OutlinedButton.icon( // ui-lint: ignore UI028 AppButton hides the label while busy
              // dart format on
                key: BoardProfileKeys.signOut,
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
          const StaggeredEntrance(index: 4, enabled: true, child: ProfileVersionText()),
        ],
      ),
    );
  }
}

/// One item of the profile: icon, full text and an arrow, in a card with a spring touch.
class _ProfileItem extends StatelessWidget {
  const _ProfileItem({required this.icon, required this.label, required this.onTap, super.key});

  static const double _minHeight = 64.0;

  final AppIconPair icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Row(
        children: [
          Icon(icon.regular, color: context.colors.primary),
          const SizedBox(width: AppTheme.space16),
          Expanded(child: Text(label, style: context.text.titleMedium)),
          Icon(AppIcons.chevronRight.regular),
        ],
      ),
    ),
  );
}
