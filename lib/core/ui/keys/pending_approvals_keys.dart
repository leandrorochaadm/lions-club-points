// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da tela de aprovações pendentes (`PendingApprovalsPage`).
abstract final class PendingApprovalsKeys {
  static const Key list = Key('pending-approvals-list');

  static Key request(String id) => Key('pending-approvals-request-$id');

  static Key approve(String id) => Key('pending-approvals-approve-$id');

  static Key reject(String id) => Key('pending-approvals-reject-$id');
}
