import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';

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
  void initState() {
    super.initState();
    // O fluxo do Google sai da página e volta. Se a conta já tem a identidade
    // ligada e a marcação continua na conta, a autorização acabou de voltar:
    // é aqui que a configuração se fecha.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authRepositoryProvider);
      if (auth.hasGoogleIdentity && auth.mustChangePassword) {
        _finishGoogle();
      }
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  /// Fecha a configuração depois que a autorização do Google volta.
  Future<void> _finishGoogle() async {
    setState(() => _submitting = const AsyncLoading());
    final state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).finishGoogleSetup().unwrap(),
    );
    if (!mounted) return;
    setState(() => _submitting = state);
    if (state is! AsyncError) ref.invalidate(authChangesProvider);
  }

  /// O login é o WhatsApp: é contra ele que a senha nova é comparada.
  String get _login => ref.read(authRepositoryProvider).currentLogin ?? '';

  Future<bool> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    setState(() => _submitting = const AsyncLoading());
    final state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .changeOwnPassword(_password.text)
          .unwrap(),
    );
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
                maxWidth: AppTheme.maxContentWidth,
              ),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppTheme.space24),
                  children: [
                    const SizedBox(height: AppTheme.space24),
                    Text(S.newPasswordTitle, style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppTheme.space12),
                    Text(S.newPasswordHint, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppTheme.space24),
                    // Sem "Usar a minha conta Google": a porta saiu junto com a
                    // da tela de entrada, e as duas tinham de sair juntas —
                    // `finishGoogleSetup` troca a senha por uma aleatória de 40
                    // caracteres, então uma conta que ligasse o Google aqui e
                    // não tivesse o botão de entrar lá ficaria sem porta
                    // nenhuma. O retorno da autorização (`initState`) continua
                    // sendo atendido, para quem ligou o Google antes disto.
                    TextFormField(
                      key: ChangePasswordKeys.password,
                      controller: _password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: S.newPassword,
                      ),
                      validator: (value) =>
                          PasswordPolicy.validate(value ?? '', login: _login),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    TextFormField(
                      key: ChangePasswordKeys.confirmation,
                      controller: _confirmation,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: S.confirmPassword,
                      ),
                      // Digitada às cegas: errar aqui trancaria a pessoa para
                      // fora, e não há recuperação por e-mail neste sistema.
                      validator: (value) =>
                          PasswordPolicy.confirm(_password.text, value ?? ''),
                    ),
                    const SizedBox(height: AppTheme.space24),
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
