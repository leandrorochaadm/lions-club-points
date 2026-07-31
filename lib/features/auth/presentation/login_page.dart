import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';

/// Tela de entrada.
///
/// Um dos três lugares em que o brasão do Lions aparece — os outros são o
/// convite de instalação e o ícone do aplicativo. Dentro do sistema, o
/// cabeçalho traz só o nome do clube em texto.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  /// Senha escondida por padrão; o botão do campo revela quando pedido.
  bool _obscurePassword = true;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<bool> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    setState(() => _submitting = const AsyncLoading());

    final state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .signInWithPassword(
            username: _username.text.trim(),
            password: _password.text,
          )
          .unwrap(),
    );

    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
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
                  const SizedBox(height: AppTheme.space32),
                  Image.asset(
                    'assets/images/logo.png',
                    height: 96,
                    semanticLabel: 'Lions Clube',
                  ),
                  const SizedBox(height: AppTheme.space16),
                  Text(
                    S.appName,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.space32),
                  // Sem "Entrar com o Google": quem ainda não tem acesso tocava
                  // nele por hábito, o provedor criava uma conta com o Gmail e
                  // a pessoa caía em `NoClubView`, sem clube nenhum. A porta
                  // foi retirada da interface; o repositório continua sabendo
                  // fazer, para o dia em que a decisão for revista.
                  TextFormField(
                    key: LoginKeys.username,
                    controller: _username,
                    decoration: const InputDecoration(
                      labelText: S.whatsApp,
                      hintText: S.loginWhatsAppHint,
                    ),
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.username],
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ? S.requiredField : null,
                  ),
                  const SizedBox(height: AppTheme.space16),
                  TextFormField(
                    key: LoginKeys.password,
                    controller: _password,
                    decoration: InputDecoration(
                      labelText: S.password,
                      suffixIcon: IconButton(
                        key: LoginKeys.togglePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        tooltip: _obscurePassword
                            ? S.showPassword
                            : S.hidePassword,
                      ),
                    ),
                    obscureText: _obscurePassword,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _signIn(),
                    validator: (value) =>
                        (value ?? '').isEmpty ? S.requiredField : null,
                  ),
                  const SizedBox(height: AppTheme.space24),
                  // Sem envio de e-mail na 1ª versão: a redefinição passa pela
                  // outra pessoa do clube, e o texto diz isso sem rodeio.
                  Text(S.forgotPassword, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppTheme.space24),
                  // "Tenho um convite", e não "Cadastrar meu clube": o
                  // cadastro deixou de ser a porta de entrada. Quem funda um
                  // clube chega com um link, e quem não tem link não tem o que
                  // fazer no formulário do clube.
                  TextButton(
                    key: LoginKeys.registerClub,
                    onPressed: () => context.go(Routes.invite),
                    child: const Text(S.haveInvite),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SubmitBar(
        label: S.signIn,
        state: _submitting,
        onSubmit: _signIn,
        onSuccess: () => context.go(Routes.club),
      ),
    );
  }
}
