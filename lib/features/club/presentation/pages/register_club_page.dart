import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/club/presentation/widgets/access_created_dialog.dart';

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

  AsyncValue<void> _submitting = const AsyncData(null);

  /// Preenchido quando a falha aponta um campo — o CNPJ já cadastrado é o caso
  /// real aqui, e ele merece destaque no campo, não uma faixa genérica.
  String? _cnpjError;

  /// Guardado para a tela de sucesso poder mostrar o acesso do secretário.
  RegisteredClub? _registered;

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
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<bool> _submit() async {
    setState(() => _cnpjError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return false;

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

    // Não há credencial a preencher: o login de cada um é o próprio WhatsApp,
    // que o formulário acima já pediu.
    final state = await AsyncValue.guard(
      () async =>
          _registered = await ref.read(registerClubProvider)(draft).unwrap(),
    );

    if (mounted) setState(() => _submitting = state);
    return true;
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
              key: RegisterClubKeys.nameField,
              controller: _name,
              decoration: const InputDecoration(labelText: S.clubName),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space16),
            TextFormField(
              key: RegisterClubKeys.cnpjField,
              controller: _cnpj,
              decoration: InputDecoration(
                labelText: S.cnpj,
                hintText: S.cnpjHint,
                errorText: _cnpjError,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [Masks.cnpj],
              validator: Validators.cnpj,
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: RegisterClubKeys.cityField,
                    controller: _city,
                    decoration: const InputDecoration(labelText: S.city),
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.required,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: TextFormField(
                    key: RegisterClubKeys.stateField,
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
                    key: RegisterClubKeys.divisionField,
                    controller: _division,
                    decoration: const InputDecoration(labelText: S.division),
                    textCapitalization: TextCapitalization.characters,
                    validator: Validators.required,
                  ),
                ),
                const SizedBox(width: AppTheme.space12),
                Expanded(
                  child: TextFormField(
                    key: RegisterClubKeys.districtField,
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
              key: RegisterClubKeys.addressField,
              controller: _address,
              decoration: const InputDecoration(labelText: S.fullAddress),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.presidentSection, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space8),
            TextFormField(
              key: RegisterClubKeys.presidentNameField,
              controller: _presidentName,
              decoration: const InputDecoration(labelText: S.name),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              key: RegisterClubKeys.presidentPhoneField,
              controller: _presidentPhone,
              decoration: const InputDecoration(
                labelText: S.whatsApp,
                hintText: S.whatsAppHint,
              ),
              keyboardType: TextInputType.phone,
              inputFormatters: [Masks.phone],
              validator: Validators.whatsApp,
            ),
            const SizedBox(height: AppTheme.space24),
            Text(S.secretarySection, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space8),
            TextFormField(
              key: RegisterClubKeys.secretaryNameField,
              controller: _secretaryName,
              decoration: const InputDecoration(labelText: S.name),
              textCapitalization: TextCapitalization.words,
              validator: Validators.required,
            ),
            const SizedBox(height: AppTheme.space12),
            TextFormField(
              key: RegisterClubKeys.secretaryPhoneField,
              controller: _secretaryPhone,
              decoration: const InputDecoration(
                labelText: S.whatsApp,
                hintText: S.whatsAppHint,
              ),
              keyboardType: TextInputType.phone,
              inputFormatters: [Masks.phone],
              validator: Validators.whatsApp,
            ),
            const SizedBox(height: AppTheme.space24),
            // Nenhum campo de usuário ou senha: o login das duas pessoas é o
            // próprio WhatsApp, já informado acima. Pedir credenciais aqui
            // seria fazer o presidente inventar dois dados que ninguém vai
            // lembrar — e é onde um leigo trava.
            Text(S.registerClubFootnote, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      bottomBar: SubmitBar(
        key: RegisterClubKeys.submitBar,
        label: S.registerAndStart,
        state: _submitting,
        onSubmit: _submit,
        // Falha que aponta campo não vira faixa: destaca o campo.
        onFieldError: (failure) => setState(() => _cnpjError = failure.message),
        onSuccess: () async {
          ref.invalidate(currentClubProvider);
          final registered = _registered;
          // O presidente precisa sair daqui sabendo como avisar o secretário.
          // Sem esta parada, ele cai no ranking e não descobre sozinho que o
          // secretário já tem acesso, nem com que dados.
          if (registered != null && registered.secretaryIsReady) {
            await showAccessCreatedDialog(
              context,
              ref,
              memberName: registered.club.secretaryName,
              clubName: registered.club.name,
              login: registered.secretaryLogin!,
            );
          }
          if (context.mounted) context.go(Routes.club);
        },
      ),
    );
  }
}
