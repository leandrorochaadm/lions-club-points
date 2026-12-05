// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves dos avisos de aprovações pendentes.
abstract final class ApprovalNoticesKeys {
  static const Key installGuideCard = Key('approval-notices-install-guide-card');

  static const Key installGuideDismiss = Key('approval-notices-install-guide-dismiss');

  static const Key reminderOptInCard = Key('approval-notices-reminder-opt-in-card');

  static const Key reminderOptInButton = Key('approval-notices-reminder-opt-in-button');

  static const Key reminderOptInError = Key('approval-notices-reminder-opt-in-error');
}
