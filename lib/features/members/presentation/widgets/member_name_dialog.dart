import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppSheetHeader, AppSpacing, AppTextField, showAppBottomSheet;

/// Cadastro de um associado avulso.
Future<void> addMemberDialog(
  BuildContext context,
  WidgetRef ref,
  String clubId,
) async {
  final name = await _askName(context, title: S.add);
  if (name == null) return;

  final result = await ref
      .read(memberRepositoryProvider)
      .add(clubId: clubId, firstName: name.firstName, lastName: name.lastName);
  if (!context.mounted) return;
  _apply(context, ref, result);
}

/// Correção de nome. A alteração fica registrada no histórico, por gatilho.
Future<void> renameMemberDialog(
  BuildContext context,
  WidgetRef ref,
  Member member,
) async {
  final name = await _askName(
    context,
    title: S.editName,
    initial: member.fullName,
  );
  if (name == null) return;

  final result = await ref
      .read(memberRepositoryProvider)
      .rename(
        memberId: member.id,
        firstName: name.firstName,
        lastName: name.lastName,
      );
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
      showProblem(context, failure.message);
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
}) => showAppBottomSheet<({String firstName, String lastName})>(
  context,
  builder: (context) => _MemberNameSheet(title: title, initial: initial),
);

class _MemberNameSheet extends StatefulWidget {
  const _MemberNameSheet({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_MemberNameSheet> createState() => _MemberNameSheetState();
}

class _MemberNameSheetState extends State<_MemberNameSheet> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(Member.splitFullName(_controller.text));
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    // The inset keeps the field and the buttons above the keyboard.
    padding: EdgeInsets.fromLTRB(
      AppSpacing.s16,
      0,
      AppSpacing.s16,
      AppSpacing.s16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s16,
        children: [
          AppSheetHeader(title: widget.title, showClose: false),
          AppTextField(
            key: MemberNameDialogKeys.nameField,
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: S.name,
              helperText: S.fullNameRequired,
              helperMaxLines: 3,
              errorMaxLines: 3,
            ),
            validator: (value) => Member.splitFullName(value ?? '') == null ? S.fullNameRequired : null,
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              AppButton(
                key: MemberNameDialogKeys.backButton,
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.of(context).pop(),
                label: S.back,
              ),
              AppButton(key: MemberNameDialogKeys.saveButton, onPressed: _save, label: S.save),
            ],
          ),
        ],
      ),
    ),
  );
}
