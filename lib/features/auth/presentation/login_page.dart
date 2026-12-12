import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/auth/data/demo_account.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_check.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';
import 'package:lions_club_points/features/auth/presentation/sign_in_error_label.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_sign_in_notice_label.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppPasswordField, resetAutofillForm;

/// Tela de entrada.
///
/// Um dos três lugares em que o brasão do Lions aparece — os outros são o
/// convite de instalação e o ícone do aplicativo. Dentro do sistema, o
/// cabeçalho traz só o nome do clube em texto.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.destination});

  // REQ-061
  /// Link asked for before signing in, if any.
  final String? destination;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<bool> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return false;
    await _authenticate(username: _username.text.trim(), password: _password.text, checkRequest: true);
    return true;
  }

  /// Signs in with the public demo account. Not through the [SubmitBar], so the
  /// success navigation happens here.
  Future<void> _signInDemo() async {
    if (_submitting.isLoading) return;
    final shown = await _authenticate(
      username: DemoAccount.login,
      password: DemoAccount.password,
      checkRequest: false,
    );
    if (mounted && shown.hasValue) context.go(signInLanding(widget.destination));
  }

  /// Signs in and shows the result. [checkRequest] looks for a membership request behind a refused credential.
  Future<AsyncValue<void>> _authenticate({
    required String username,
    required String password,
    required bool checkRequest,
  }) async {
    setState(() => _submitting = const AsyncLoading());

    final state = await AsyncValue.guard(
      () => ref
          .read(authRepositoryProvider)
          .signInWithPassword(
            username: username,
            password: password,
          )
          .unwrap(),
    );

    // A senha errada é o caso normal, e quem a mostra é esta tela: ela não passa
    // por `AsyncView` nem por `SubmitBar` com faixa, então tem evento próprio.
    final error = state.error;
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted) {
      ref
          .read(telemetryProvider)
          .track(
            state.hasError ? AppEvent.loginFailed : AppEvent.loginSucceeded,
            props: state.hasError
                ? {EventProps.reason: error is Failure ? failureReasonOf(error) : 'unexpected'}
                : const {},
          );
    }

    // Web: a failed sign-in leaves the browser's hidden autofill form behind,
    // and Chrome keeps pushing the old password back into the field.
    if (state.hasError) resetAutofillForm();
    // REQ-004: a refused credential gets this screen's own notice; telemetry above keeps the original failure.
    final rejection = SignInCheck.rejection(state.error);
    // REQ-002, REQ-003: a refused credential may belong to a request awaiting approval or rejected. Asked before `shown`
    // is set, so the button stays locked until the answer.
    // REQ-072: an old username is not a WhatsApp number, so there is no request to look for.
    final mayHaveRequest = checkRequest && !SignInCheck.isUsername(username);
    final notice = rejection == SignInError.credentialsRejected && mayHaveRequest && mounted
        ? await _requestNotice()
        : null;
    final shown = rejection == null
        ? state
        : AsyncError<void>(AuthFailure(notice?.label ?? rejection.label), state.stackTrace!);
    if (mounted) setState(() => _submitting = shown);
    return shown;
  }

  // REQ-002: any error means no notice, so the screen falls back to the refused credential one.
  Future<MembershipRequestSignInNotice?> _requestNotice() async {
    final answer = await AsyncValue.guard(
      () => ref
          .read(checkMembershipRequestOnSignInProvider)(
            whatsApp: Fmt.digits(_username.text),
            password: _password.text,
          )
          .unwrap(),
    );
    return answer.value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        // `Center` com `SingleChildScrollView`, e não uma `ListView`: a lista
        // ocupa toda a altura e alinha no topo por natureza, então não há como
        // centralizar dentro dela. Esta combinação centra o conteúdo quando ele
        // cabe e **rola** quando não cabe — que é o caso do teclado aberto num
        // celular baixo. Sem a rolagem, o campo de senha ficaria embaixo do
        // teclado, sem alcance.
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.space24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.maxContentWidth,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  // `min` para a coluna medir só o que tem — é o que permite
                  // ao `Center` centrá-la. Com `max` ela esticaria e o
                  // alinhamento voltaria a ser no topo.
                  mainAxisSize: MainAxisSize.min,
                  // Campos ocupam a largura disponível até `maxContentWidth`;
                  // os textos se centram sozinhos pelo `textAlign`.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      // Proporcional à **altura** da tela, não à largura: o que
                      // aperta aqui é a vertical — celular baixo, ou teclado
                      // aberto. Preso entre 108 e 240 para não sumir no
                      // aparelho pequeno nem dominar a tela do computador.
                      //
                      // Os 18,45% dão 144 px no aparelho de referência do
                      // projeto (360x780) — metade a mais que os 96 px que a
                      // tela tinha antes. Os limites acompanham a mesma
                      // proporção.
                      height: (MediaQuery.sizeOf(context).height * 0.1845).clamp(
                        108.0,
                        240.0,
                      ),
                      semanticLabel: 'Lions Clube',
                    ),
                    const SizedBox(height: AppTheme.space16),
                    Text(
                      S.appName,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.space32),
                    TextFormField(
                      key: LoginKeys.username,
                      controller: _username,
                      decoration: const InputDecoration(
                        labelText: S.whatsApp,
                        hintText: S.loginWhatsAppHint,
                      ),
                      // REQ-072: a text keyboard, because the old username of a board member has letters.
                      keyboardType: TextInputType.text,
                      // **A máscara é o teto de dígitos, não enfeite.** Sem
                      // ela este era o único campo de WhatsApp do aplicativo
                      // que aceitava mais de onze dígitos: quem digitasse com
                      // o `+55` montava outro endereço técnico, o Supabase
                      // respondia `invalid_credentials`, e a tela dizia
                      // "WhatsApp ou senha não conferem" — mandando procurar
                      // defeito na senha. É a tela que menos perdoa esse erro,
                      // porque quem não entrou não tem como investigar.
                      // REQ-072: text with letters goes through unmasked.
                      inputFormatters: [Masks.phoneOrUsername],
                      autofillHints: const [AutofillHints.username],
                      validator: (value) => Validators.required(value) ?? SignInCheck.login(value ?? '')?.label,
                    ),
                    const SizedBox(height: AppTheme.space16),
                    AppPasswordField(
                      key: LoginKeys.password,
                      toggleKey: LoginKeys.togglePassword,
                      controller: _password,
                      labelText: S.password,
                      onSubmitted: (_) => _signIn(),
                      validator: (value) => SignInCheck.password(value ?? '')?.label,
                    ),
                    const SizedBox(height: AppTheme.space24),
                    // Sem envio de e-mail na 1ª versão: a redefinição passa pela
                    // outra pessoa do clube, e o texto diz isso sem rodeio.
                    Text(
                      S.forgotPassword,
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.space16),
                    // Pushed, so the request screen shows the back arrow.
                    OutlinedButton(
                      key: LoginKeys.membershipRequest,
                      onPressed: () => context.push(Routes.membershipRequest),
                      child: const Text(S.membershipRequestTitle),
                    ),
                    const SizedBox(height: AppTheme.space16),
                    OutlinedButton.icon(
                      key: LoginKeys.demo,
                      onPressed: _submitting.isLoading ? null : _signInDemo,
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text(S.demoSignIn),
                    ),
                    const SizedBox(height: AppTheme.space32),
                    // Fim do conteúdo rolável, não rodapé do `Scaffold`: o
                    // `bottomNavigationBar` já é do `SubmitBar`. Com o teclado
                    // aberto o rótulo sai da vista, e tudo bem — é diagnóstico,
                    // não parte do fluxo.
                    const VersionLabel(key: LoginKeys.version),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SubmitBar(
        label: S.signIn,
        state: _submitting,
        onSubmit: _signIn,
        // REQ-061
        onSuccess: () => context.go(signInLanding(widget.destination)),
      ),
    );
  }
}
