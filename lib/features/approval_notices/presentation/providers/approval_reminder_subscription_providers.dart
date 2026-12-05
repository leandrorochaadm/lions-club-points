import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/approval_notices/data/datasources/approval_reminder_subscription_remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/data/repositories/approval_reminder_subscription_repository_impl.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/web_push_client.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/disable_approval_reminders.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/enable_approval_reminders.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'approval_reminder_subscription_providers.g.dart';

/// The Web Push of the browser; overridden in tests.
@Riverpod(keepAlive: true)
WebPushClient webPushClient(Ref ref) => WebPushClient();

@Riverpod(keepAlive: true)
ApprovalReminderSubscriptionRemoteDataSource approvalReminderSubscriptionRemoteDataSource(Ref ref) =>
    ApprovalReminderSubscriptionRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
ApprovalReminderSubscriptionRepository approvalReminderSubscriptionRepository(Ref ref) =>
    ApprovalReminderSubscriptionRepositoryImpl(
      ref.watch(approvalReminderSubscriptionRemoteDataSourceProvider),
      ref.watch(webPushClientProvider),
      vapidPublicKey: AppConfig.vapidPublicKey,
    );

@riverpod
EnableApprovalReminders enableApprovalReminders(Ref ref) =>
    EnableApprovalReminders(ref.watch(approvalReminderSubscriptionRepositoryProvider));

@riverpod
DisableApprovalReminders disableApprovalReminders(Ref ref) =>
    DisableApprovalReminders(ref.watch(approvalReminderSubscriptionRepositoryProvider));

/// Whether the reminder is already on in this device. A failure turns into the error of the provider.
// REQ-039
@riverpod
Future<bool> approvalRemindersEnabled(Ref ref) =>
    ref.watch(approvalReminderSubscriptionRepositoryProvider).isEnabled().unwrap();
