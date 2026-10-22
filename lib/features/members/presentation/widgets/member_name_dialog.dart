import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Cadastro de um associado avulso.
Future<void> addMemberDialog(
  BuildContext context,
  WidgetRef ref,
  Club club,
) async {
  final name = await _askName(context, title: S.add);
  if (name == null) return;

  final result = await ref.read(manageMembersProvider).add(club, name.firstName, name.lastName);
  if (!context.mounted) return;
  _apply(context, ref, result);
}

/// Correção de nome.
Future<void> renameMemberDialog(
  BuildContext context,
  WidgetRef ref,
  Club club,
  Member member,
) async {
  final name = await _askName(
    context,
    title: S.editName,
    initial: member.fullName,
  );
  if (name == null) return;

  final result = await ref.read(manageMembersProvider).rename(club, member, name.firstName, name.lastName);
  if (!context.mounted) return;
  _apply(context, ref, result);
}

void _apply(BuildContext context, WidgetRef ref, Result<Object?> result) {
  if (!context.mounted) return;
  switch (result) {
    case Success():
      ref.invalidate(clubMembersProvider);
      ref.invalidate(clubRankingProvider);
    case Failed(:final failure):
      showDone(context, failure.message);
  }
}

/// Pede o nome completo.
///
/// A divisão em nome e sobrenome é feita pelo domínio — 'nome e sobrenome
/// obrigatórios' é exigência do clube, e a validação aqui só impede o envio de
/// algo que o domínio recusaria.
Future<({String firstName, String lastName})?> _askName(
  BuildContext context, {
  required String title,
  String? initial,
}) {
  final controller = TextEditingController(text: initial);
  final formKey = GlobalKey<FormState>();

  return showDialog<({String firstName, String lastName})>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: TextFormField(
          key: MemberNameDialogKeys.nameField,
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: S.name,
            helperText: S.fullNameRequired,
          ),
          validator: (value) => Member.splitFullName(value ?? '') == null ? S.fullNameRequired : null,
        ),
      ),
      actionsPadding: const EdgeInsets.all(AppTheme.space12),
      actions: [
        TextButton(
          key: MemberNameDialogKeys.backButton,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.back),
        ),
        ElevatedButton(
          key: MemberNameDialogKeys.saveButton,
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(Member.splitFullName(controller.text));
          },
          child: const Text(S.save),
        ),
      ],
    ),
  );
}
