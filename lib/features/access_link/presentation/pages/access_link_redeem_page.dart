import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';
import 'package:lions_club_points/features/access_link/presentation/access_link_redeem_error_label.dart';
import 'package:lions_club_points/features/access_link/presentation/access_link_redeem_fields.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppIcons,
        AppPasswordField,
        AppSpacing,
        AppTextField,
        Skeleton,
        SkeletonBox,
        StaggeredEntrance,
        StateSwitcher,
        resetAutofillForm;

/// What the body of the screen shows.
enum _RedeemBody { checking, notValid, form }

/// "Criar senha pelo link" screen. Public: whoever opens it has no access yet.
class AccessLinkRedeemPage extends ConsumerStatefulWidget {
  const AccessLinkRedeemPage({this.token, super.key});

  /// Value of `?link=`.
  final String? token;

  @override
  ConsumerState<AccessLinkRedeemPage> createState() => _AccessLinkRedeemPageState();
}

class _AccessLinkRedeemPageState extends ConsumerState<AccessLinkRedeemPage> {
  final _formKey = GlobalKey<FormState>();
  final _whatsApp = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();

  AsyncValue<void> _submitting = const AsyncData(null);

  String? _whatsAppError; // REQ-012: warning of the database about the WhatsApp field

  /// Credential of an access already saved. The link works only once, so after
  /// this is set a new tap only signs in.
  ({String whatsApp, String password})? _saved;

  /// Whether the link still asks for WhatsApp and password.
  AsyncValue<bool> _linkCheck = const AsyncLoading();

  @override
  void initState() {
    super.initState();
    _checkLink();
  }

  // REQ-017
  Future<void> _checkLink() async {
    final check = await AsyncValue.guard(() => ref.read(previewAccessLinkProvider)(widget.token ?? '').unwrap());
    if (mounted) setState(() => _linkCheck = check);
  }

  @override
  void dispose() {
    _whatsApp.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  // REQ-015
  Future<bool> _submit() async {
    // The keyboard action does not go through the lock of the `SubmitBar`.
    if (_submitting.isLoading) return false;
    // REQ-012: the warning of the last answer is cleared before sending again.
    // The state goes to loading along with it, so the bar does not read the old
    // error as the answer of this tap.
    if (_whatsAppError != null) {
      setState(() {
        _whatsAppError = null;
        _submitting = const AsyncLoading();
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return false;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      if (_submitting.isLoading) setState(() => _submitting = const AsyncData(null));
      return false;
    }
    setState(() => _submitting = const AsyncLoading());

    final state = await AsyncValue.guard(() async {
      final credential = _saved ??= await _redeem();
      await ref
          .read(authRepositoryProvider)
          .signInWithPassword(username: credential.whatsApp, password: credential.password)
          .unwrap();
    });

    // Web: a failed submit leaves the browser's hidden autofill form behind,
    // and Chrome keeps pushing the old password back into the field.
    if (state.hasError) resetAutofillForm();
    if (mounted) setState(() => _submitting = state);
    return true;
  }

  /// Saves the access through the link, or throws what kept it from being saved.
  Future<({String whatsApp, String password})> _redeem() async {
    final credential = (whatsApp: Fmt.digits(_whatsApp.text), password: _password.text);
    final error = await ref
        .read(redeemAccessLinkProvider)(
          token: widget.token ?? '',
          whatsApp: _whatsApp.text,
          password: _password.text,
          passwordConfirmation: _passwordConfirmation.text,
        )
        .unwrap();
    if (error == null) return credential;
    // REQ-012: only the number in use points at a field; the others go to the banner.
    final field = switch (error) {
      AccessLinkRedeemError.whatsAppInUse => AccessLinkRedeemFields.whatsApp,
      AccessLinkRedeemError.passwordTooShort ||
      AccessLinkRedeemError.passwordMismatch ||
      AccessLinkRedeemError.linkNotValid => null,
    };
    throw ValidationFailure(error.label, field: field);
  }

  // REQ-012
  bool _showFieldError(FieldFailure failure) {
    if (failure.field != AccessLinkRedeemFields.whatsApp) return false;
    setState(() => _whatsAppError = failure.message);
    return true;
  }

  // REQ-010
  String? _validatePassword(String? value) =>
      PasswordPolicy.isLongEnough(value ?? '') ? null : AccessLinkRedeemError.passwordTooShort.label;

  // REQ-010
  String? _validatePasswordConfirmation(String? value) =>
      PasswordPolicy.confirms(_password.text, value ?? '') ? null : AccessLinkRedeemError.passwordMismatch.label;

  @override
  Widget build(BuildContext context) {
    // REQ-017: a link that is no longer valid asks for nothing. A failed check
    // opens the form, and the redemption decides when saving.
    final bodyState = switch (_linkCheck) {
      AsyncValue(isLoading: true) => _RedeemBody.checking,
      AsyncData(value: false) => _RedeemBody.notValid,
      _ => _RedeemBody.form,
    };
    final body = switch (bodyState) {
      _RedeemBody.checking => _buildChecking(),
      _RedeemBody.notValid => _buildNotValid(),
      _RedeemBody.form => _buildForm(),
    };

    return AppScaffold(
      title: S.accessLinkRedeemTitle,
      bottomBar: bodyState == _RedeemBody.form
          ? SubmitBar(
              key: AccessLinkRedeemKeys.submitBar,
              label: S.save,
              state: _submitting,
              onSubmit: _submit,
              onFieldError: _showFieldError,
              // REQ-015, REQ-072: the session is open by now, so the guard picks the first screen of each
              // account: the member goes to the activities to mark attendance, the board to the pending approvals.
              onSuccess: () => context.go(Routes.home),
            )
          : null,
      body: StateSwitcher(state: bodyState, child: body),
    );
  }

  Widget _buildChecking() => const KeyedSubtree(
    key: AccessLinkRedeemKeys.checking,
    child: Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s16,
          children: [
            Skeleton(
              child: Column(
                spacing: AppSpacing.s8,
                children: [
                  SkeletonBox(height: AppSpacing.s48),
                  SkeletonBox(height: AppSpacing.s48),
                ],
              ),
            ),
            Text(S.accessLinkChecking, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );

  // REQ-017
  Widget _buildNotValid() => KeyedSubtree(
    key: AccessLinkRedeemKeys.notValid,
    child: StaggeredEntrance(
      index: 0,
      enabled: true,
      child: EmptyView(icon: AppIcons.cancelled.regular, title: S.accessLinkNotValid),
    ),
  );

  Widget _buildForm() {
    final fields = <Widget>[
      AppTextField(
        key: AccessLinkRedeemKeys.whatsApp,
        controller: _whatsApp,
        labelText: S.whatsApp,
        hintText: S.whatsAppHint,
        keyboardType: TextInputType.phone,
        textCapitalization: TextCapitalization.none,
        inputFormatters: [Masks.phone],
        autofillHints: const [AutofillHints.username],
        validator: Validators.whatsApp,
        textInputAction: TextInputAction.next,
        errorText: _whatsAppError,
        onChanged: (_) {
          // REQ-012
          if (_whatsAppError != null) setState(() => _whatsAppError = null);
        },
      ),
      AppPasswordField(
        key: AccessLinkRedeemKeys.password,
        toggleKey: AccessLinkRedeemKeys.togglePassword,
        controller: _password,
        labelText: S.password,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.newPassword],
        validator: _validatePassword,
      ),
      AppPasswordField(
        key: AccessLinkRedeemKeys.passwordConfirmation,
        toggleKey: AccessLinkRedeemKeys.togglePasswordConfirmation,
        controller: _passwordConfirmation,
        labelText: S.confirmPassword,
        autofillHints: const [AutofillHints.newPassword],
        onSubmitted: (_) => _submit(),
        validator: _validatePasswordConfirmation,
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: KeyedSubtree(
        key: AccessLinkRedeemKeys.form,
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s16,
              children: [
                for (final (index, field) in fields.indexed)
                  StaggeredEntrance(index: index, enabled: true, child: field),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
