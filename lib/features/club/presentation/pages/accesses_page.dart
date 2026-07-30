import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/presentation/widgets/access_created_dialog.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Quem tem acesso ao clube.
///
/// Só duas pessoas lançam. Na virada da diretoria, o acesso passa por aqui —
/// sem depender do administrador da plataforma.
class AccessesPage extends ConsumerWidget {
  const AccessesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AppScaffold(
      title: S.accessTitle,
      body: AsyncView(
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final accesses = ref.watch(clubAccessesProvider(club.id));
          final members = ref.watch(clubMembersProvider(club.id));

          return AsyncView(
            value: accesses,
            onRetry: () => ref.invalidate(clubAccessesProvider(club.id)),
            data: (accesses) => ListView(
              children: [
                for (final role in ClubRole.values)
                  _RoleSection(
                    role: role,
                    access: accesses
                        .where((access) => access.role == role)
                        .firstOrNull,
                    members: members.value ?? const [],
                    clubId: club.id,
                  ),
                const Divider(),
                const Footnote(S.accessFootnote),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RoleSection extends ConsumerWidget {
  const _RoleSection({
    required this.role,
    required this.access,
    required this.members,
    required this.clubId,
  });

  final ClubRole role;
  final ClubAccess? access;
  final List<Member> members;
  final String clubId;

  /// Concede o acesso a quem ainda não tem conta — o caminho do secretário.
  ///
  /// Duas perguntas: **qual associado** é a pessoa e **qual o WhatsApp dela**.
  /// Não se pede usuário nem senha, porque não há o que inventar: o número é o
  /// login e também a senha inicial, que a própria pessoa troca ao entrar.
  ///
  /// O aviso de saída do ranking aparece antes de confirmar, como exige o
  /// requisito, e a mensagem pronta para o WhatsApp aparece depois — sem ela o
  /// presidente ficaria sem saber como avisar.
  Future<void> _grant(BuildContext context, WidgetRef ref) async {
    final member = await _pickMember(context, members);
    if (member == null || !context.mounted) return;

    final whatsApp = await askWhatsApp(context, member.fullName);
    if (whatsApp == null || !context.mounted) return;

    final confirmed = await confirmAction(
      context,
      title: S.grantAccessQuestion(role.label.toLowerCase(), member.fullName),
      message: S.grantAccessWarning(member.fullName),
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final login = Fmt.digits(whatsApp);
    final result = await ref.read(grantAccessProvider)(
      clubId: clubId,
      role: role,
      memberId: member.id,
      username: login,
      password: login,
    );
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref
          ..invalidate(clubAccessesProvider(clubId))
          // O mandato do ano nasce daqui: quem recebeu o acesso sai do
          // ranking.
          ..invalidate(clubRankingProvider);
        await showAccessCreatedDialog(
          context,
          ref,
          memberName: member.fullName,
          clubName: ref.read(currentClubProvider).value?.name ?? '',
          login: login,
        );
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  /// Devolve o acesso a quem perdeu a senha — ou perdeu a conta do Google.
  ///
  /// Resolve dentro do clube, "no mesmo dia", sem acionar o administrador da
  /// plataforma: a senha volta a ser o WhatsApp da pessoa, que ela já sabe, e
  /// o sistema exige uma senha nova assim que ela entrar.
  Future<void> _resetAccess(
    BuildContext context,
    WidgetRef ref,
    ClubAccess current,
  ) async {
    final confirmed = await confirmAction(
      context,
      title: S.resetAccessQuestion(current.memberName),
      message: S.resetAccessWarning(current.memberName),
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref
        .read(clubAccessRepositoryProvider)
        .resetAccess(role);
    if (!context.mounted) return;

    switch (result) {
      case Success(value: final login):
        // A mesma mensagem da concessão: o presidente sai daqui com o texto
        // pronto para colar, em vez de ter que explicar por conta própria.
        await showAccessCreatedDialog(
          context,
          ref,
          memberName: current.memberName,
          clubName: ref.read(currentClubProvider).value?.name ?? '',
          login: login,
        );
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  /// Troca a pessoa que ocupa o cargo.
  ///
  /// O aviso antes de confirmar é requisito: o associado escolhido **sai do
  /// ranking** e não concorre ao prêmio do ano, embora as presenças dele
  /// continuem sendo registradas. Ninguém deve descobrir isso depois.
  Future<void> _changePerson(BuildContext context, WidgetRef ref) async {
    final member = await _pickMember(context, members);
    if (member == null || !context.mounted) return;

    final confirmed = await confirmAction(
      context,
      title: S.grantAccessQuestion(role.label.toLowerCase(), member.fullName),
      message: S.grantAccessWarning(member.fullName),
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final current = access;
    if (current == null) {
      showDone(context, 'Peça à pessoa que entre uma vez para criar o acesso.');
      return;
    }

    final result = await ref
        .read(clubAccessRepositoryProvider)
        .transfer(
          accessId: current.id,
          memberId: member.id,
          authUserId: current.authUserId,
        );
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref
          ..invalidate(clubAccessesProvider(clubId))
          // O mandato mudou: quem saiu volta a concorrer, quem entrou sai.
          ..invalidate(clubRankingProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = access;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(role.label.toUpperCase()),
        if (current == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              AppTheme.space8,
              AppTheme.screenPadding,
              AppTheme.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.noAccessYet, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppTheme.space8),
                OutlinedButton(
                  key: AccessesKeys.grantButton(role),
                  onPressed: () => _grant(context, ref),
                  child: const Text(S.grantAccess),
                ),
              ],
            ),
          )
        else
          ListTile(
            title: Text(current.memberName, style: theme.textTheme.bodyLarge),
            subtitle: current.identity == null
                ? null
                : Text(current.identity!, style: theme.textTheme.bodySmall),
            trailing: PopupMenuButton<String>(
              key: AccessesKeys.moreMenu(role),
              onSelected: (value) async {
                if (value == 'change') {
                  await _changePerson(context, ref);
                  return;
                }
                await _resetAccess(context, ref, current);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: AccessesKeys.changeOption(role),
                  value: 'change',
                  child: const Text(S.changePerson),
                ),
                PopupMenuItem(
                  key: AccessesKeys.resetOption(role),
                  value: 'reset',
                  child: const Text(S.resetPassword),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Pede o WhatsApp da pessoa — o único dado necessário para criar o acesso.
///
/// O número é o login **e** a senha inicial. Não se pede usuário nem senha
/// porque não há o que inventar: a pessoa já sabe o próprio número, e o
/// presidente não precisa guardar nada. A senha vale só até o primeiro acesso,
/// quando o sistema obriga a trocá-la.
Future<String?> askWhatsApp(BuildContext context, String memberName) {
  final phone = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Acesso de $memberName'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              S.grantAccessWhatsAppHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              key: AccessesKeys.whatsAppField,
              controller: phone,
              autofocus: true,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: S.whatsApp),
              validator: Validators.whatsApp,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: AccessesKeys.whatsAppBack,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.back),
        ),
        ElevatedButton(
          key: AccessesKeys.whatsAppConfirm,
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(phone.text);
          },
          child: const Text(S.confirm),
        ),
      ],
    ),
  );
}

/// Escolhe o associado que passa a ocupar o cargo.
Future<Member?> _pickMember(BuildContext context, List<Member> members) {
  final sorted = [...members.where((member) => member.active)]
    ..sort((a, b) => a.fullName.compareTo(b.fullName));

  return showDialog<Member>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text(S.changePerson),
      children: [
        for (final member in sorted)
          SimpleDialogOption(
            key: AccessesKeys.memberOption(member.id),
            onPressed: () => Navigator.of(context).pop(member),
            child: Text(member.fullName),
          ),
      ],
    ),
  );
}
