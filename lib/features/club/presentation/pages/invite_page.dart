import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/password_field.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// Aceite do convite: `/criar-conta?convite=LIONS-7K2MPX`.
///
/// É o único endereço em que uma conta nasce, e o único do trecho logado que
/// abre sem sessão — quem chega aqui ainda não tem conta.
///
/// **A prévia decide o que a tela mostra, e vem antes do formulário.** Sem ela,
/// a pessoa preencheria nome, número e senha para só então descobrir que o
/// convite não serve; e o seletor de cargo, que só existe no convite de
/// fundador, apareceria ou sumiria debaixo dela.
class InvitePage extends ConsumerStatefulWidget {
  const InvitePage({this.code, super.key});

  /// Código lido do endereço. Nulo quando alguém abre `/criar-conta` na mão.
  final String? code;

  @override
  ConsumerState<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends ConsumerState<InvitePage> {
  /// Primeira etapa do funil de ativação: alguém abriu o link do convite.
  ///
  /// **O código nunca vai junto** — ele é credencial: quem o tem cria conta.
  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).track(AppEvent.inviteOpened);
  }

  @override
  Widget build(BuildContext context) {
    final requested = widget.code?.trim() ?? '';
    if (requested.isEmpty) {
      return const AppScaffold(
        title: S.inviteTitle,
        body: _NoInvite(message: S.inviteInvalid),
      );
    }

    final preview = ref.watch(invitePreviewProvider(requested));

    // `listen`, e não uma emissão do `build`: a etapa é a **transição** para a
    // prévia carregada, e do `build` ela sairia a cada reconstrução.
    ref.listen(invitePreviewProvider(requested), (previous, next) {
      final status = next.value?.status;
      if (status == null) return;
      ref
          .read(telemetryProvider)
          .track(
            status == InviteStatus.valid ? AppEvent.inviteValid : AppEvent.inviteInvalid,
            props: {EventProps.reason: status.name},
          );
    });

    return AppScaffold(
      title: S.inviteTitle,
      body: AsyncView(
        value: preview,
        // **A única invalidação permitida enquanto a tela está aberta**, e ela
        // é segura: `onRetry` só existe no ramo de erro, onde formulário nenhum
        // chegou a ser montado e não há o que perder. Um `invalidate` externo
        // derrubaria a subárvore com o que a pessoa digitou.
        onRetry: () => ref.invalidate(invitePreviewProvider(requested)),
        data: (preview) => switch (preview.status) {
          // O formulário copia a prévia no `initState` e nunca mais lê o
          // provider — é a semente, não a fonte.
          InviteStatus.valid => _InviteForm(code: requested, preview: preview),
          InviteStatus.claimedByMe => _WayOut(
            message: S.inviteAlreadyYours,
            label: S.continueLabel,
            // Quem já tem vínculo nunca deve reaterrissar no cadastro; quem
            // ainda não tem clube não deve cair no ranking de clube nenhum.
            destination: preview.needsClub ? Routes.registerClub : Routes.club,
          ),
          // **Botão secundário, e não principal.** A entrada serve só a um dos
          // dois públicos que chegam aqui: o dono do acesso, deslogado. Quem
          // recebeu o link encaminhado não tem conta, e um botão em destaque
          // era lido como *a* instrução da tela — foi o que empurrou um
          // secretário convidado a tentar entrar numa conta inexistente. A
          // resposta a ele está no texto; o botão espera quem precisa dele.
          InviteStatus.claimed => const _WayOut(
            message: S.inviteAlreadyUsed,
            label: S.goToSignIn,
            destination: Routes.home,
            primary: false,
          ),
          InviteStatus.expired => const _NoInvite(message: S.inviteExpired),
          InviteStatus.unknown => const _NoInvite(message: S.inviteInvalid),
        },
      ),
    );
  }
}

/// Estados sem saída dentro do aplicativo: só o texto e o caminho de pedir
/// outro convite.
class _NoInvite extends StatelessWidget {
  const _NoInvite({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppTheme.space16),
          Text(S.inviteNoCode, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Estados que têm para onde ir: "Continuar" e "Ir para a entrada".
///
/// Abrir o mesmo link duas vezes é o caso comum — o link fica no WhatsApp para
/// sempre. Precisa terminar num lugar útil, nunca num beco.
class _WayOut extends StatelessWidget {
  const _WayOut({
    required this.message,
    required this.label,
    required this.destination,
    this.primary = true,
  });

  final String message;
  final String label;
  final String destination;

  /// `false` quando a saída atende só parte de quem lê a tela — aí ela desce a
  /// um botão de texto, e quem manda é a explicação acima.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void onPressed() => context.go(destination);

    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: primary ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
        children: [
          Text(message, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppTheme.space24),
          if (primary)
            ElevatedButton(
              key: InviteKeys.wayOutButton,
              onPressed: onPressed,
              child: Text(label),
            )
          else
            TextButton(
              key: InviteKeys.wayOutButton,
              onPressed: onPressed,
              child: Text(label),
            ),
        ],
      ),
    );
  }
}

class _InviteForm extends ConsumerStatefulWidget {
  const _InviteForm({required this.code, required this.preview});

  final String code;
  final InvitePreview preview;

  @override
  ConsumerState<_InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends ConsumerState<_InviteForm> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  /// Cópia da prévia, tirada uma vez. **O formulário nunca relê o provider**:
  /// uma releitura o derrubaria com o que já foi digitado.
  late final InvitePreview _preview = widget.preview;

  /// Vem do convite quando ele define o cargo. No de fundador começa em
  /// presidente — um seletor sem nada marcado faria a pessoa enviar e receber
  /// "preencha este campo" por algo que ela nem viu que era pergunta.
  late ClubRole? _role = _preview.role ?? ClubRole.president;

  AsyncValue<void> _submitting = const AsyncData(null);

  /// **Um estado para os dois campos de senha.** Botões independentes deixariam
  /// um visível e o outro escondido — que é justamente quando o erro de
  /// digitação passa.
  final _obscurePassword = ValueNotifier(true);

  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmationError;

  @override
  void dispose() {
    for (final controller in [_name, _phone, _password, _confirmation]) {
      controller.dispose();
    }
    _obscurePassword.dispose();
    super.dispose();
  }

  /// O login é o WhatsApp digitado agora — é contra ele que a senha é
  /// comparada, e ele muda enquanto a pessoa preenche.
  String get _login => _phone.text;

  Future<bool> _submit() async {
    setState(() {
      _nameError = null;
      _phoneError = null;
      _passwordError = null;
      _confirmationError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    setState(() => _submitting = const AsyncLoading());

    final draft = InviteSignUp(
      code: widget.code,
      fullName: _name.text.trim(),
      whatsApp: _phone.text,
      password: _password.text,
      confirmation: _confirmation.text,
      kind: _preview.kind,
      role: _role,
    );

    final state = await AsyncValue.guard(
      () => ref.read(acceptInviteProvider)(draft).unwrap(),
    );

    // Só a conta criada é etapa do funil: a falha exibida já é contada uma vez,
    // pelo `SubmitBar`, como `error_shown`.
    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted && !state.hasError) ref.read(telemetryProvider).track(AppEvent.accountCreated);

    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubName = _preview.clubName;

    return Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              children: [
                // Confirma que a pessoa abriu o link certo, antes de ela
                // digitar qualquer coisa.
                if (clubName != null)
                  Text(
                    '${S.inviteForClub}$clubName',
                    style: theme.textTheme.titleMedium,
                  ),
                const SizedBox(height: AppTheme.space16),
                TextFormField(
                  key: InviteKeys.nameField,
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: S.name,
                    hintText: S.fullNameHint,
                    errorText: _nameError,
                  ),
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                  validator: Validators.fullName,
                ),
                const SizedBox(height: AppTheme.space16),
                TextFormField(
                  key: InviteKeys.phoneField,
                  controller: _phone,
                  decoration: InputDecoration(
                    labelText: S.whatsApp,
                    hintText: S.whatsAppHint,
                    errorText: _phoneError,
                  ),
                  keyboardType: TextInputType.phone,
                  // A pessoa digita `69999990102` e vê `(69) 99999-0102`; só os
                  // dígitos seguem para o domínio.
                  inputFormatters: [Masks.phone],
                  onChanged: (_) {
                    if (_phoneError != null) setState(() => _phoneError = null);
                  },
                  validator: Validators.whatsApp,
                ),
                const SizedBox(height: AppTheme.space24),
                Text(S.invitePasswordHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppTheme.space8),
                PasswordField(
                  key: InviteKeys.passwordField,
                  toggleKey: InviteKeys.togglePassword,
                  controller: _password,
                  labelText: S.password,
                  reveal: _obscurePassword,
                  errorText: _passwordError,
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                  validator: (value) => PasswordPolicy.validate(value ?? '', login: _login),
                ),
                const SizedBox(height: AppTheme.space16),
                PasswordField(
                  key: InviteKeys.confirmationField,
                  controller: _confirmation,
                  labelText: S.confirmNewPassword,
                  // O mesmo estado do campo acima, e sem botão próprio:
                  // revelar um só é onde o erro de digitação passa.
                  reveal: _obscurePassword,
                  showToggle: false,
                  errorText: _confirmationError,
                  onChanged: (_) {
                    if (_confirmationError != null) {
                      setState(() => _confirmationError = null);
                    }
                  },
                  // Digitada às cegas: errar aqui trancaria a pessoa para fora,
                  // e não há recuperação por e-mail neste sistema.
                  validator: (value) => PasswordPolicy.confirm(_password.text, value ?? ''),
                ),
                // Só o convite de fundador pergunta o cargo. No de parceiro ele
                // vem do convite, e perguntar deixaria a pessoa escolher algo
                // que o banco vai ignorar.
                if (_preview.choosesOwnRole) ...[
                  const SizedBox(height: AppTheme.space24),
                  Text(S.inviteRoleQuestion, style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppTheme.space8),
                  Text(S.inviteChooseRole, style: theme.textTheme.bodySmall),
                  RadioGroup<ClubRole>(
                    groupValue: _role,
                    onChanged: (value) => setState(() => _role = value),
                    child: Column(
                      children: [
                        RadioListTile<ClubRole>(
                          key: InviteKeys.presidentOption,
                          value: ClubRole.president,
                          title: Text(ClubRole.president.label),
                        ),
                        RadioListTile<ClubRole>(
                          key: InviteKeys.secretaryOption,
                          value: ClubRole.secretary,
                          title: Text(ClubRole.secretary.label),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SubmitBar(
          key: InviteKeys.submitBar,
          label: S.inviteTitle,
          state: _submitting,
          onSubmit: _submit,
          onFieldError: (failure) {
            switch (failure.field) {
              case InviteSignUpFields.fullName:
                setState(() => _nameError = failure.message);
              case InviteSignUpFields.whatsApp:
                setState(() => _phoneError = failure.message);
              case InviteSignUpFields.password:
                setState(() => _passwordError = failure.message);
              case InviteSignUpFields.confirmation:
                setState(() => _confirmationError = failure.message);
              // Código e cargo não têm campo de texto onde pousar: o código
              // veio do endereço e o cargo é um seletor. Vão para a faixa.
              default:
                return false;
            }
            return true;
          },
          // O convite de fundador ainda precisa do clube; o de parceiro já sai
          // vinculado e vai direto para o ranking.
          onSuccess: () => context.go(
            _preview.needsClub ? Routes.registerClub : Routes.club,
          ),
        ),
      ],
    );
  }
}
