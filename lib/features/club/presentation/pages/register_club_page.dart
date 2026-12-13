import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/funnel_timer.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/club/presentation/widgets/invite_created_dialog.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppIcons, AppSpacing, AppTextField, Reveal, ShakeOnError, ThemeContext;

/// Cadastro do clube.
///
/// **Só dados do clube.** Quem está preenchendo já se identificou ao aceitar o
/// convite — nome, WhatsApp e cargo estão gravados na linha dele, e é de lá que
/// o banco os lê. Pedir de novo seria pedir o que o sistema já sabe, e era o
/// que permitia cadastrar um clube em nome de terceiros.
///
/// Sem aprovação de ninguém: o clube é criado na hora e quem preencheu entra no
/// cargo que escolheu. O endereço do ranking e os três tipos de participação
/// padrão já existem no primeiro acesso.
class RegisterClubPage extends ConsumerStatefulWidget {
  const RegisterClubPage({super.key});

  @override
  ConsumerState<RegisterClubPage> createState() => _RegisterClubPageState();
}

class _RegisterClubPageState extends ConsumerState<RegisterClubPage> {
  /// Letters of a Brazilian state abbreviation.
  static const _stateLength = 2;

  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _cnpj = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _division = TextEditingController();
  final _district = TextEditingController();
  final _address = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  /// Preenchidos quando a falha aponta um campo. São os dois que o domínio
  /// sabe apontar: CNPJ já cadastrado e UF inválida.
  String? _cnpjError;
  String? _stateError;

  /// Guardado para a tela de sucesso poder mostrar o convite do outro cargo.
  ClubRegistration? _registered;

  @override
  void initState() {
    super.initState();
    // Etapa do funil de ativação, e começo do seu cronômetro.
    ref.read(funnelTimerProvider).start(FunnelTimer.clubSignup);
    ref.read(telemetryProvider).track(AppEvent.clubSignupStarted);
  }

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
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<bool> _submit() async {
    setState(() {
      _cnpjError = null;
      _stateError = null;
    });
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
    );

    final state = await AsyncValue.guard(
      () async => _registered = await ref.read(registerClubProvider)(draft).unwrap(),
    );

    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted && !state.hasError) {
      ref
          .read(telemetryProvider)
          .track(
            AppEvent.clubCreated,
            props: {
              EventProps.durationMs: ?ref.read(funnelTimerProvider).stop(FunnelTimer.clubSignup),
            },
          );
    }

    if (mounted) setState(() => _submitting = state);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final invite = ref.watch(founderInviteProvider);

    // O envio só existe onde há formulário: sem convite não há barra, e é o
    // que impede o botão de aparecer sozinho sobre a mensagem do portão.
    final canRegister = invite.value?.canRegisterClub ?? false;

    return AppScaffold(
      title: S.registerMyClub,
      // **`AsyncView` aqui é o caso permitido**: ele resolve o carregamento
      // inicial, antes de existir formulário. Depois que a pessoa começa a
      // digitar, nada mais o faz voltar — o convite não é semente de campo
      // nenhum, e o único `invalidate` é o `onRetry`, que só existe no ramo de
      // erro, onde formulário nenhum chegou a ser montado. Um `invalidate`
      // externo derrubaria a subárvore levando junto o que foi digitado.
      body: AsyncView(
        value: invite,
        onRetry: () => ref.invalidate(founderInviteProvider),
        data: (invite) => invite.canRegisterClub
            ? _form(context)
            // O portão. Quem chega sem convite lê isto **no lugar** do
            // formulário — e não depois de preencher os sete campos para
            // tomar a recusa do banco no fim.
            : EmptyView(
                key: RegisterClubKeys.noInvite,
                icon: AppIcons.mail.regular,
                title: S.registerClubNeedsInviteTitle,
                hint: S.registerClubNeedsInviteHint,
              ),
      ),
      bottomBar: canRegister ? _submitBar(context) : null,
    );
  }

  Widget _form(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          Reveal(
            id: 'register-club-identity',
            child: Column(
              children: [
                AppTextField(
                  key: RegisterClubKeys.nameField,
                  controller: _name,
                  labelText: S.clubName,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: Validators.required,
                ),
                const SizedBox(height: AppSpacing.s16),
                ShakeOnError(
                  trigger: _cnpjError,
                  child: AppTextField(
                    key: RegisterClubKeys.cnpjField,
                    controller: _cnpj,
                    labelText: S.cnpj,
                    hintText: S.cnpjHint,
                    errorText: _cnpjError,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [Masks.cnpj],
                    // O aviso sai assim que a pessoa mexe no número. Preso até o
                    // próximo envio, ele acusa de errado o que já foi corrigido.
                    onChanged: (_) {
                      if (_cnpjError != null) setState(() => _cnpjError = null);
                    },
                    validator: Validators.cnpj,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Reveal(
            id: 'register-club-place',
            delay: context.motion.staggerInterval,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: AppTextField(
                        key: RegisterClubKeys.cityField,
                        controller: _city,
                        labelText: S.city,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        validator: Validators.required,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: ShakeOnError(
                        trigger: _stateError,
                        child: AppTextField(
                          key: RegisterClubKeys.stateField,
                          controller: _state,
                          labelText: S.state,
                          errorText: _stateError,
                          inputFormatters: [LengthLimitingTextInputFormatter(_stateLength)],
                          showClearButton: false,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) {
                            if (_stateError != null) {
                              setState(() => _stateError = null);
                            }
                          },
                          validator: Validators.required,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        key: RegisterClubKeys.divisionField,
                        controller: _division,
                        labelText: S.division,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        validator: Validators.required,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: AppTextField(
                        key: RegisterClubKeys.districtField,
                        controller: _district,
                        labelText: S.district,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        validator: Validators.required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                AppTextField(
                  key: RegisterClubKeys.addressField,
                  controller: _address,
                  labelText: S.fullAddress,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.required,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Reveal(
            id: 'register-club-footnote',
            delay: context.motion.staggerInterval * 2,
            child: Text(S.registerClubFootnote, style: context.text.bodySmall),
          ),
        ],
      ),
    );
  }

  Widget _submitBar(BuildContext context) => SubmitBar(
    key: RegisterClubKeys.submitBar,
    label: S.registerAndStart,
    state: _submitting,
    onSubmit: _submit,
    // Falha que aponta campo não vira faixa: destaca o campo.
    //
    // **Só CNPJ e UF.** A tabela do clube tem duas colunas únicas — CNPJ e
    // slug —, e aceitar qualquer campo aqui marcaria de vermelho um dado
    // correto. O que a tela não conhece volta para a faixa, com o texto
    // genérico: dizer qual dado colidiu revelaria o cadastro de outro
    // clube a quem só está preenchendo um formulário.
    onFieldError: (failure) {
      switch (failure.field) {
        case 'cnpj':
          setState(() => _cnpjError = failure.message);
        case ClubDraftFields.state:
          setState(() => _stateError = failure.message);
        // Campo que esta tela não tem — a faixa mostra a mensagem.
        default:
          return false;
      }
      return true;
    },
    onSuccess: () async {
      ref.invalidate(currentClubProvider);
      final registered = _registered;
      // O fundador precisa sair daqui com o convite do outro dirigente na
      // mão. Sem esta parada, ele cai no ranking e não descobre sozinho que
      // existe um convite a copiar.
      if (registered != null) {
        await showInviteCreatedDialog(
          context,
          ref,
          invite: registered.partnerInvite,
          clubName: registered.club.name,
        );
      }
      if (context.mounted) context.go(Routes.club);
    },
  );
}
