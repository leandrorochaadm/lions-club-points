import 'package:flutter/foundation.dart';

/// Thrown by a decision that did not go through, so that its button shakes instead of showing the check. The person
/// was already told why.
final class DecisionNotDone implements Exception {
  const DecisionNotDone();
}

/// `onError` of the decision buttons: anything but a [DecisionNotDone] is a bug and is still reported.
void reportDecisionError(Object error, StackTrace stack) {
  if (error is DecisionNotDone) return;
  FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
}
