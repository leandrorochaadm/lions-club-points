import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/approval_notices/data/datasources/approval_reminder_subscription_remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/data/repositories/approval_reminder_subscription_repository_impl.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/disable_approval_reminders.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/enable_approval_reminders.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/approval_reminder_subscription_fakes.dart';
import '../../../helpers/web_push_client_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('approval reminder subscription providers', () {
    // REQ-039: the reminder subscription is wired from the Supabase client and the browser up to the use cases
    test('should wire the data source, repository and use cases to the graph', () {
      final push = FakeWebPushClient();
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
          webPushClientProvider.overrideWithValue(push),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(webPushClientProvider), same(push));
      expect(
        container.read(approvalReminderSubscriptionRemoteDataSourceProvider),
        isA<ApprovalReminderSubscriptionRemoteDataSource>(),
      );
      expect(
        container.read(approvalReminderSubscriptionRepositoryProvider),
        isA<ApprovalReminderSubscriptionRepositoryImpl>(),
      );
      expect(container.read(enableApprovalRemindersProvider), isA<EnableApprovalReminders>());
      expect(container.read(disableApprovalRemindersProvider), isA<DisableApprovalReminders>());
    });

    // REQ-039: turning the reminder on and off goes through the repository of the graph
    test('should use the repository of the graph in the use cases', () async {
      final repository = FakeApprovalReminderSubscriptionRepository();
      final container = ProviderContainer(
        overrides: [approvalReminderSubscriptionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      await container.read(enableApprovalRemindersProvider)(device: DeviceKind.androidPhone, isStandalone: false);
      await container.read(disableApprovalRemindersProvider)();

      expect(repository.enableCalls, 1);
      expect(repository.disableCalls, 1);
    });

    // REQ-039: the screen reads from the repository whether the reminder is on in this device
    test('should expose whether the reminder is on', () async {
      for (final isOn in [true, false]) {
        final repository = FakeApprovalReminderSubscriptionRepository()..isEnabledResult = Result.success(isOn);
        final container = ProviderContainer(
          retry: (_, _) => null,
          overrides: [approvalReminderSubscriptionRepositoryProvider.overrideWithValue(repository)],
        );
        addTearDown(container.dispose);
        container.listen(approvalRemindersEnabledProvider, (_, _) {});

        expect(await container.read(approvalRemindersEnabledProvider.future), isOn);
        expect(repository.isEnabledCalls, 1);
      }
    });

    // REQ-039: when checking whether the reminder is on fails, the provider is in error
    test('should fail when the check fails', () async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..isEnabledResult = const Result.failure(NetworkFailure());
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [approvalReminderSubscriptionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(approvalRemindersEnabledProvider, (_, _) {});

      await expectLater(container.read(approvalRemindersEnabledProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(approvalRemindersEnabledProvider).error, isA<NetworkFailure>());
    });
  });
}
