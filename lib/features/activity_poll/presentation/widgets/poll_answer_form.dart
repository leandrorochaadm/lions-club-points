import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_answer_error_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_choice_label.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppHaptic,
        AppSpacing,
        AppTextField,
        ChoicePicker,
        ExpandReveal,
        ShakeOnError,
        ThemeContext,
        ValueSwitcher;

typedef PollAnswerSubmit =
    Future<Result<PollAnswerError?>> Function({required Map<DateTime, PollChoice?> choices, int? guestCount});

/// "Going" or "not going" for each day of an activity, plus the guests the member takes along.
///
/// Refusals and failures show inside the form, so it also works inside a sheet.
// REQ-062
class PollAnswerForm extends StatefulWidget {
  const PollAnswerForm({
    super.key,
    required this.activity,
    required this.onSubmit,
    this.initial,
    this.onAnswered,
    this.onDone,
  });

  final Activity activity;
  final PollResponse? initial;
  final PollAnswerSubmit onSubmit;

  /// Called as soon as the answer is saved.
  final VoidCallback? onAnswered;

  /// Called after the success check of the button.
  final VoidCallback? onDone;

  @override
  State<PollAnswerForm> createState() => _PollAnswerFormState();
}

class _PollAnswerFormState extends State<PollAnswerForm> {
  late final Map<DateTime, PollChoice?> _choices = {
    for (final day in widget.activity.days) day: widget.initial?.choices[day],
  };
  late final TextEditingController _guestCount = TextEditingController(
    text: _isGoing ? '${widget.initial?.guestCount ?? ''}' : '',
  );
  PollAnswerError? _refusal;
  String? _failureMessage;

  // REQ-062: the number of guests is only asked when going
  bool get _isGoing => _choices.containsValue(PollChoice.going);

  @override
  void dispose() {
    _guestCount.dispose();
    super.dispose();
  }

  void _choose(DateTime day, PollChoice choice) => setState(() {
    _choices[day] = choice;
    if (_refusal == PollAnswerError.choiceMissing || !_isGoing) _refusal = null;
  });

  void _clearGuestCountError() {
    if (_refusal == PollAnswerError.guestCountMissing) setState(() => _refusal = null);
  }

  // The button stays locked, with a spinner, until this future ends.
  Future<void> _send() async {
    setState(() {
      _refusal = null;
      _failureMessage = null;
    });
    final result = await widget.onSubmit(choices: Map.of(_choices), guestCount: int.tryParse(_guestCount.text));
    if (!mounted) return;
    switch (result) {
      case Success(value: null):
        unawaited(AppHaptic.success.play());
        widget.onAnswered?.call();
      case Success(value: final refusal?):
        setState(() => _refusal = refusal);
        throw const _AnswerNotSaved();
      case Failed(:final failure):
        setState(() => _failureMessage = failure.message);
        throw const _AnswerNotSaved();
    }
  }

  void _onSendError(Object error, StackTrace stack) {
    if (error is _AnswerNotSaved) return;
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
  }

  @override
  Widget build(BuildContext context) {
    final refusal = _refusal;
    final choiceError = refusal == PollAnswerError.choiceMissing ? refusal?.label : null;
    final guestCountError = refusal == PollAnswerError.guestCountMissing ? refusal?.label : null;
    final formError = switch (refusal) {
      PollAnswerError.choiceMissing || PollAnswerError.guestCountMissing => null,
      PollAnswerError.pollNotFound || PollAnswerError.pollClosed || PollAnswerError.activityCanceled => refusal?.label,
      null => _failureMessage,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // REQ-064: one choice per day; activities longer than one day show the date above each choice
        for (final (index, day) in _choices.keys.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.s12),
          if (_choices.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s4),
              child: Text(Fmt.dayMonth(day), key: ActivityPollAnswerKeys.day(day), style: context.text.titleSmall),
            ),
          ChoicePicker<PollChoice>(
            options: PollChoice.values,
            selected: _choices[day],
            labelOf: (choice) => choice.label,
            keyOf: (choice) => ActivityPollAnswerKeys.choice(day, choice.apiValue),
            onChanged: (choice) => _choose(day, choice),
          ),
        ],
        ShakeOnError(
          trigger: choiceError,
          child: _FormError(areaKey: ActivityPollAnswerKeys.choiceError, message: choiceError),
        ),
        ExpandReveal(
          expanded: _isGoing,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s16),
            child: ShakeOnError(
              trigger: guestCountError,
              child: AppTextField(
                key: ActivityPollAnswerKeys.guestCount,
                controller: _guestCount,
                labelText: S.pollGuestCount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: guestCountError,
                onChanged: (_) => _clearGuestCountError(),
              ),
            ),
          ),
        ),
        ShakeOnError(
          trigger: formError,
          child: _FormError(areaKey: ActivityPollAnswerKeys.formError, message: formError),
        ),
        const SizedBox(height: AppSpacing.s16),
        AppButton(
          key: ActivityPollAnswerKeys.sendButton,
          label: S.sendPollAnswer,
          expand: true,
          // No errorTrigger: the failed send already shakes and vibrates the button, and both would vibrate twice.
          showSuccess: true,
          successLabel: S.submitDone,
          onSuccessDone: widget.onDone,
          onError: _onSendError,
          onPressed: _send,
        ),
      ],
    );
  }
}

/// Keeps the button from showing the success check; the form already says what went wrong.
final class _AnswerNotSaved implements Exception {
  const _AnswerNotSaved();
}

/// A warning that fades in where the problem is; takes no space while there is none.
class _FormError extends StatelessWidget {
  const _FormError({required this.areaKey, required this.message});

  final Key areaKey;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return ValueSwitcher(
      valueKey: message ?? '',
      child: message == null
          ? const SizedBox.shrink()
          : Padding(
              key: areaKey,
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: Text(message, style: context.text.bodySmall?.copyWith(color: context.colors.error)),
            ),
    );
  }
}
