import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/presentation/reminder_subscription_error_label.dart';

void main() {
  group('ReminderSubscriptionErrorLabel', () {
    // REQ-039: every reason why the reminder was not turned on has its own screen text
    test('should label every reminder subscription error', () {
      expect(
        {for (final error in ReminderSubscriptionError.values) error: error.label},
        {
          ReminderSubscriptionError.notPhone: S.reminderNotPhone,
          ReminderSubscriptionError.needsHomeScreen: S.reminderNeedsHomeScreen,
          ReminderSubscriptionError.unsupported: S.reminderUnsupported,
          ReminderSubscriptionError.permissionDenied: S.reminderPermissionDenied,
          ReminderSubscriptionError.notBoard: S.reminderNotBoard,
        },
      );
      expect(S.reminderNotPhone, 'Os avisos só chegam no celular.');
      expect(S.reminderNeedsHomeScreen, 'Coloque o aplicativo na tela inicial para receber avisos.');
      expect(S.reminderUnsupported, 'Este celular não recebe avisos.');
      expect(S.reminderPermissionDenied, 'Os avisos estão bloqueados neste celular. Libere nas configurações.');
      expect(S.reminderNotBoard, 'Só a Diretoria recebe avisos.');
    });
  });
}
