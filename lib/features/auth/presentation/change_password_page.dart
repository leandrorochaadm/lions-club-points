import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:tekton_core/tekton_core.dart' show AppPasswordField, AppSpacing;
import 'package:lions_club_points/core/theme/lions_sizes.dart';

/// Troca obrigatória da senha, no primeiro acesso.
///
/// O acesso nasce com o WhatsApp da pessoa como usuário **e** como senha — a
/// credencial mais simples de comunicar, porque o presidente não precisa
/// passar nada que ela já não saiba. O preço é que o número circula: está no
/// grupo do clube e na agenda de dezenas de associados.
///
/// Esta tela é o que paga esse preço. Por isso **não tem saída**: sem botão de
/// voltar, sem fechar, e o roteador devolve para cá qualquer endereço que se
/// tente alcançar antes de trocar. Deixar pular tornaria a senha fraca
/// permanente, e aí a simplicidade teria custado a segurança de verdade.
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  /// O login é o WhatsApp: é contra ele que a senha nova é comparada.
  String get _login => ref.read(authRepositoryProvider).currentLogin ?? '';

  Future<bool> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    setState(() => _submitting = const AsyncLoading());
    final state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).changeOwnPassword(_password.text).unwrap(),
    );
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted && !state.hasError) ref.read(telemetryProvider).track(AppEvent.passwordChanged);
    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      // Sem saída: nem pelo gesto de voltar do celular.
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: LionsSizes.maxContentWidth,
              ),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  children: [
                    const SizedBox(height: AppSpacing.s24),
                    Text(S.newPasswordTitle, style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.s12),
                    Text(S.newPasswordHint, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.s24),
                    AppPasswordField(
                      key: ChangePasswordKeys.password,
                      toggleKey: ChangePasswordKeys.togglePassword,
                      controller: _password,
                      labelText: S.newPassword,
                      autofillHints: null,
                      validator: (value) => PasswordPolicy.validate(value ?? '', login: _login),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppPasswordField(
                      key: ChangePasswordKeys.confirmation,
                      toggleKey: ChangePasswordKeys.toggleConfirmation,
                      controller: _confirmation,
                      labelText: S.confirmPassword,
                      autofillHints: null,
                      validator: (value) => PasswordPolicy.confirm(_password.text, value ?? ''),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Text(
                      S.newPasswordFootnote,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SubmitBar(
          label: S.savePassword,
          state: _submitting,
          onSubmit: _submit,
          // O roteador reavalia sozinho quando a marcação sai da conta.
          onSuccess: () => ref.invalidate(authChangesProvider),
        ),
      ),
    );
  }
}
