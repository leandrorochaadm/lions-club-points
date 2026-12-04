import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// The WhatsApp of a member, or nothing when there is no number to show.
// REQ-041
class MemberWhatsAppTile extends StatelessWidget {
  const MemberWhatsAppTile({required this.whatsApp, super.key});

  final String? whatsApp;

  @override
  Widget build(BuildContext context) {
    final number = whatsApp;

    return AnimatedSwitcher(
      duration: context.duration((motion) => motion.fast),
      child: number == null
          ? const SizedBox.shrink()
          : ListTile(
              key: MemberWhatsAppKeys.tile,
              leading: const Icon(Icons.chat_outlined),
              title: const Text(S.whatsApp),
              subtitle: Text(Fmt.phone(number)),
            ),
    );
  }
}
