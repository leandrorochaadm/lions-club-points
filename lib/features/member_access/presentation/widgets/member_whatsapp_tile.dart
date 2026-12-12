import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppListTile, ValueSwitcher;

/// The WhatsApp of a member, or nothing when there is no number to show.
// REQ-041
class MemberWhatsAppTile extends StatelessWidget {
  const MemberWhatsAppTile({required this.whatsApp, super.key});

  final String? whatsApp;

  @override
  Widget build(BuildContext context) {
    final number = whatsApp;

    return ValueSwitcher(
      valueKey: number,
      child: number == null
          ? const SizedBox.shrink()
          : AppListTile(
              key: MemberWhatsAppKeys.tile,
              leading: Icon(AppIcons.whatsapp.regular),
              title: S.whatsApp,
              subtitle: Fmt.phone(number),
            ),
    );
  }
}
