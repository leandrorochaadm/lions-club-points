import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys/membership_request_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/presentation/widgets/club_lookup_section.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_error_label.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_fields.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppPasswordField, StaggeredEntrance, resetAutofillForm;

/// "Criar cadastro" screen. Public: whoever opens it has no account yet.
class MembershipRequestPage extends ConsumerStatefulWidget {
  const MembershipRequestPage({super.key});

  @override
  ConsumerState<MembershipRequestPage> createState() => _MembershipRequestPageState();
}

class _MembershipRequestPageState extends ConsumerState<MembershipRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _detailsFormKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _whatsApp = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();

  /// Chosen city, used by the next parts of the form.
  // ignore: unused_field
  City? _city;

  /// Chosen club, used to send the membership request.
  CityClub? _club;

  AsyncValue<void> _submitting = const AsyncData(null);

  /// Warning of the database about the name field.
  String? _fullNameError;

  String? _whatsAppError; // REQ-012: warning of the database about the WhatsApp field

  @override
  void dispose() {
    _fullName.dispose();
    _whatsApp.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  Future<bool> _submit() async {
    // The keyboard action does not go through the lock of the `SubmitBar`.
    if (_submitting.isLoading) return false;
    // REQ-011, REQ-012: the notice of the last answer is cleared before sending again. A
    // forced error keeps the form invalid until the field is rebuilt. The state
    // goes to loading along with it, so the bar does not read the old error as
    // the answer of this tap.
    if (_fullNameError != null || _whatsAppError != null) {
      setState(() {
        _fullNameError = null;
        _whatsAppError = null;
        _submitting = const AsyncLoading();
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return false;
    }
    // No short circuit: every warning shows at once.
    final isClubFormValid = _formKey.currentState?.validate() ?? false;
    final isDetailsFormValid = _detailsFormKey.currentState?.validate() ?? false;
    final club = _club;
    if (!isClubFormValid || !isDetailsFormValid || club == null) {
      if (_submitting.isLoading) setState(() => _submitting = const AsyncData(null));
      return false;
    }
    setState(() => _submitting = const AsyncLoading());

    final state = await AsyncValue.guard(() async {
      final error = await ref
          .read(submitMembershipRequestProvider)(
            clubId: club.id,
            fullName: _fullName.text,
            whatsApp: _whatsApp.text,
            password: _password.text,
            passwordConfirmation: _passwordConfirmation.text,
          )
          .unwrap();
      // A request that was not sent must never look like a success.
      if (error == null) return;
      // REQ-011, REQ-012: the answers of the database are pointed at their fields; the others go to the banner.
      final field = switch (error) {
        MembershipRequestError.duplicateName => MembershipRequestFields.fullName,
        MembershipRequestError.whatsAppInUse => MembershipRequestFields.whatsApp,
        MembershipRequestError.fullNameMissing ||
        MembershipRequestError.passwordTooShort ||
        MembershipRequestError.passwordMismatch => null,
      };
      throw ValidationFailure(error.label, field: field);
    });

    // Web: a failed submit leaves the browser's hidden autofill form behind,
    // and Chrome keeps pushing the old password back into the field.
    if (state.hasError) resetAutofillForm();
    if (mounted) setState(() => _submitting = state);
    return true;
  }

  // REQ-013: the request waits for the board; the screen says so and goes back to sign in.
  void _onSent() {
    showDone(context, S.membershipRequestSent);
    GoRouter.maybeOf(context)?.go(Routes.home);
  }

  // REQ-011, REQ-012
  bool _showFieldError(FieldFailure failure) {
    switch (failure.field) {
      case MembershipRequestFields.fullName:
        setState(() => _fullNameError = failure.message);
        return true;
      case MembershipRequestFields.whatsApp:
        setState(() => _whatsAppError = failure.message);
        return true;
      default:
        return false;
    }
  }

  // REQ-010
  String? _validatePassword(String? value) =>
      PasswordPolicy.isLongEnough(value ?? '') ? null : MembershipRequestError.passwordTooShort.label;

  // REQ-010
  String? _validatePasswordConfirmation(String? value) =>
      PasswordPolicy.confirms(_password.text, value ?? '') ? null : MembershipRequestError.passwordMismatch.label;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: S.membershipRequestTitle,
      bottomBar: SubmitBar(
        key: MembershipRequestKeys.submitBar,
        label: S.sendMembershipRequest,
        state: _submitting,
        onSubmit: _submit,
        onFieldError: _showFieldError,
        onSuccess: _onSent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.space16,
          children: [
            KeyedSubtree(
              key: MembershipRequestKeys.form,
              child: Form(
                key: _formKey,
                child: ClubLookupSection(
                  onCityChanged: (city) => setState(() => _city = city),
                  onClubChanged: (club) => setState(() => _club = club),
                ),
              ),
            ),
            KeyedSubtree(
              key: MembershipRequestKeys.details,
              child: AutofillGroup(
                child: Form(key: _detailsFormKey, child: _buildDetails()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetails() {
    final fields = <Widget>[
      TextFormField(
        key: MembershipRequestKeys.fullName,
        controller: _fullName,
        decoration: const InputDecoration(labelText: S.name, hintText: S.fullNameHint),
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.name],
        validator: Validators.fullName,
        forceErrorText: _fullNameError,
        onChanged: (_) {
          // REQ-011
          if (_fullNameError != null) setState(() => _fullNameError = null);
        },
      ),
      TextFormField(
        key: MembershipRequestKeys.whatsApp,
        controller: _whatsApp,
        decoration: const InputDecoration(labelText: S.whatsApp, hintText: S.whatsAppHint),
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        inputFormatters: [Masks.phone],
        autofillHints: const [AutofillHints.username],
        validator: Validators.whatsApp,
        forceErrorText: _whatsAppError,
        onChanged: (_) {
          // REQ-012
          if (_whatsAppError != null) setState(() => _whatsAppError = null);
        },
      ),
      AppPasswordField(
        key: MembershipRequestKeys.password,
        toggleKey: MembershipRequestKeys.togglePassword,
        controller: _password,
        labelText: S.password,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.newPassword],
        validator: _validatePassword,
      ),
      AppPasswordField(
        key: MembershipRequestKeys.passwordConfirmation,
        toggleKey: MembershipRequestKeys.togglePasswordConfirmation,
        controller: _passwordConfirmation,
        labelText: S.confirmPassword,
        autofillHints: const [AutofillHints.newPassword],
        onSubmitted: (_) => _submit(),
        validator: _validatePasswordConfirmation,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.space16,
      children: [
        for (final (index, field) in fields.indexed) StaggeredEntrance(index: index, enabled: true, child: field),
      ],
    );
  }
}
