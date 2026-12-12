import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, AppIcons;

/// A saída do sistema — encerrar a sessão e voltar para a entrada.
///
/// **Um lugar só, porque são dois passos e a ordem importa.** Encerrar a sessão
/// sem sair da rota deixa a tela logada no ar, agora sem sessão para carregar
/// nada; sair da rota sem encerrar a sessão devolve o usuário ao sistema no
/// próximo toque. Estava escrito à mão na gaveta do clube e na tela de quem
/// ainda não tem clube — e faltava inteiro na área do administrador.
Future<void> signOutAndGoHome(BuildContext context, WidgetRef ref) async {
  // REQ-039: before ending the session, because the server only accepts it from someone signed in.
  await _forgetReminderDevice(ref);
  await ref.read(authRepositoryProvider).signOut();
  // Depois do `await` o widget pode já ter saído da árvore.
  if (context.mounted) context.go(Routes.home);
}

/// Longest wait for the reminder cleanup before signing out anyway.
const Duration _reminderCleanupTimeout = Duration(
  seconds: 5,
); // ui-lint: ignore UI002 network timeout of REQ-039, not an animation

/// Stops the reminder of this device.
// REQ-039
Future<void> _forgetReminderDevice(WidgetRef ref) async {
  try {
    // A `Failed` result is ignored on purpose: the reminder never stops the sign out.
    await ref.read(disableApprovalRemindersProvider)().timeout(_reminderCleanupTimeout);
  } catch (_) {
    // Same reason: the provider may throw without Supabase started, and the network may hang.
  }
}

/// Botão de sair para a `AppBar`, nas telas que **não têm gaveta**.
///
/// Onde existe `ClubMenu`, a saída é um item dela, junto das outras opções de
/// configuração. A área do administrador tem duas telas e nenhum menu: sem este
/// botão, quem entra como administrador da plataforma não tem por onde sair.
///
/// Icon plus visible label, never a mute icon. The `Future` goes straight to
/// `onPressed`, so the button stays locked until the sign out ends.
class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton(
    key: SignOutKeys.button,
    label: S.signOut,
    variant: AppButtonVariant.dangerText,
    leadingIcon: AppIcons.logout.regular,
    onPressed: () => signOutAndGoHome(context, ref),
  );
}
