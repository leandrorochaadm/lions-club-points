import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// Cadastro do clube.
///
/// Sem aprovação de ninguém: o clube é criado na hora e quem preencheu entra
/// como presidente. O endereço do ranking e os três tipos de atividade padrão
/// já existem no primeiro acesso.
class RegisterClubPage extends ConsumerStatefulWidget {
  const RegisterClubPage({super.key});

  @override
  ConsumerState<RegisterClubPage> createState() => _RegisterClubPageState();
}

class _RegisterClubPageState extends ConsumerState<RegisterClubPage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _cnpj = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _division = TextEditingController();
  final _district = TextEditingController();
  final _address = TextEditingController();
  final _presidentName = TextEditingController();
  final _presidentPhone = TextEditingController();
  final _secretaryName = TextEditingController();
  final _secretaryPhone = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  /// Preenchido quando a falha aponta um campo — o CNPJ já cadastrado é o caso
  /// real aqui, e ele merece destaque no campo, não uma faixa genérica.
  String? _cnpjError;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _cnpj,
      _city,
      _state,
      _division,
      _district,
      _address,
      _presidentName,
      _presidentPhone,
      _secretaryName,
      _secretaryPhone,
      _username,
      _password,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _cnpjError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = const AsyncLoading());

    final draft = ClubDraft(
      name: _name.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim().toUpperCase(),
      division: _division.text.trim(),
      district: _district.text.trim(),
      cnpj: _cnpj.text,
      address: _address.text.trim(),
      presidentName: _presidentName.text.trim(),
      presidentWhatsApp: _presidentPhone.text,
      secretaryName: _secretaryName.text.trim(),
      secretaryWhatsApp: _secretaryPhone.text,
    );

    final state = await AsyncValue.guard(
      () => ref
          .read(registerClubProvider)(
            draft,
            username: _username.text.trim(),
            password: _password.text,
          )
          .unwrap(),
    );

    if (mounted) setState(() => _submitting = state);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      title: S.registerMyClub,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: S.clubName),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              controller: _cnpj,
              decoration: InputDecoration(
                labelText: S.cnpj,
                errorText: _cnpjError,
              ),
              keyboardType: TextInputType.number,
              validator: Validators.cnpj,
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _city,
                    decoration: const InputDecoration(labelText: S.city),
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.required,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: TextFormField(
                    controller: _state,
                    decoration: const InputDecoration(labelText: S.state),
                    maxLength: 2,
                    textCapitalization: TextCapitalization.characters,
                    validator: Validators.required,
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _division,
                    decoration: const InputDecoration(labelText: S.division),
                    textCapitalization: TextCapitalization.characters,
                    validator: Validators.required,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: TextFormField(
                    controller: _district,
                    decoration: const InputDecoration(labelText: S.district),
                    textCapitalization: TextCapitalization.characters,
                    validator: Validators.required,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: S.fullAddress),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.presidentSection, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space8),
            TextFormField(
              controller: _presidentName,
              decoration: const InputDecoration(labelText: S.name),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              controller: _presidentPhone,
              decoration: const InputDecoration(labelText: S.whatsApp),
              keyboardType: TextInputType.phone,
              validator: Validators.whatsApp,
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.secretarySection, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space8),
            TextFormField(
              controller: _secretaryName,
              decoration: const InputDecoration(labelText: S.name),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              controller: _secretaryPhone,
              decoration: const InputDecoration(labelText: S.whatsApp),
              keyboardType: TextInputType.phone,
              validator: Validators.whatsApp,
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.accessSection, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space4),
            Text(S.accessSectionHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              controller: _username,
              decoration: const InputDecoration(
                labelText: S.username,
                helperText: S.usernameHint,
              ),
              autofillHints: const [AutofillHints.newUsername],
              validator: (value) {
                final username = (value ?? '').trim();
                if (username.isEmpty) return S.requiredField;
                // O nome de usuário vira endereço técnico no provedor de
                // login: espaço e acento o tornariam inválido.
                if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(username)) {
                  return S.invalidUsername;
                }
                return null;
              },
            ),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              controller: _password,
              decoration: const InputDecoration(labelText: S.password),
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              validator: (value) {
                if ((value ?? '').isEmpty) return S.requiredField;
                if ((value ?? '').length < 6) return S.passwordTooShort;
                return null;
              },
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.registerClubFootnote, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      bottomBar: SubmitBar(
        label: S.registerAndStart,
        state: _submitting,
        onSubmit: _submit,
        // Falha que aponta campo não vira faixa: destaca o campo.
        onFieldError: (failure) => setState(() => _cnpjError = failure.message),
        onSuccess: () {
          ref.invalidate(currentClubProvider);
          context.go(Routes.club);
        },
      ),
    );
  }
}
