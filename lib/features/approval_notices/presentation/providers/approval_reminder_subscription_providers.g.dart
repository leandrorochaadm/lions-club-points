// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'approval_reminder_subscription_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Web Push of the browser; overridden in tests.

@ProviderFor(webPushClient)
final webPushClientProvider = WebPushClientProvider._();

/// The Web Push of the browser; overridden in tests.

final class WebPushClientProvider
    extends $FunctionalProvider<WebPushClient, WebPushClient, WebPushClient>
    with $Provider<WebPushClient> {
  /// The Web Push of the browser; overridden in tests.
  WebPushClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webPushClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webPushClientHash();

  @$internal
  @override
  $ProviderElement<WebPushClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WebPushClient create(Ref ref) {
    return webPushClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebPushClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebPushClient>(value),
    );
  }
}

String _$webPushClientHash() => r'5df7732e802545ca93fa0a0277be9e03aa3a5b01';

@ProviderFor(approvalReminderSubscriptionRemoteDataSource)
final approvalReminderSubscriptionRemoteDataSourceProvider =
    ApprovalReminderSubscriptionRemoteDataSourceProvider._();

final class ApprovalReminderSubscriptionRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ApprovalReminderSubscriptionRemoteDataSource,
          ApprovalReminderSubscriptionRemoteDataSource,
          ApprovalReminderSubscriptionRemoteDataSource
        >
    with $Provider<ApprovalReminderSubscriptionRemoteDataSource> {
  ApprovalReminderSubscriptionRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approvalReminderSubscriptionRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$approvalReminderSubscriptionRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ApprovalReminderSubscriptionRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ApprovalReminderSubscriptionRemoteDataSource create(Ref ref) {
    return approvalReminderSubscriptionRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    ApprovalReminderSubscriptionRemoteDataSource value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<ApprovalReminderSubscriptionRemoteDataSource>(
            value,
          ),
    );
  }
}

String _$approvalReminderSubscriptionRemoteDataSourceHash() =>
    r'5b67be4794a8121a81ab8e8a813cce63fd6a288c';

@ProviderFor(approvalReminderSubscriptionRepository)
final approvalReminderSubscriptionRepositoryProvider =
    ApprovalReminderSubscriptionRepositoryProvider._();

final class ApprovalReminderSubscriptionRepositoryProvider
    extends
        $FunctionalProvider<
          ApprovalReminderSubscriptionRepository,
          ApprovalReminderSubscriptionRepository,
          ApprovalReminderSubscriptionRepository
        >
    with $Provider<ApprovalReminderSubscriptionRepository> {
  ApprovalReminderSubscriptionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approvalReminderSubscriptionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$approvalReminderSubscriptionRepositoryHash();

  @$internal
  @override
  $ProviderElement<ApprovalReminderSubscriptionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ApprovalReminderSubscriptionRepository create(Ref ref) {
    return approvalReminderSubscriptionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApprovalReminderSubscriptionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<ApprovalReminderSubscriptionRepository>(value),
    );
  }
}

String _$approvalReminderSubscriptionRepositoryHash() =>
    r'f8148200712a5c9bc827b4d281a520e3fad3a533';

@ProviderFor(enableApprovalReminders)
final enableApprovalRemindersProvider = EnableApprovalRemindersProvider._();

final class EnableApprovalRemindersProvider
    extends
        $FunctionalProvider<
          EnableApprovalReminders,
          EnableApprovalReminders,
          EnableApprovalReminders
        >
    with $Provider<EnableApprovalReminders> {
  EnableApprovalRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'enableApprovalRemindersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$enableApprovalRemindersHash();

  @$internal
  @override
  $ProviderElement<EnableApprovalReminders> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EnableApprovalReminders create(Ref ref) {
    return enableApprovalReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EnableApprovalReminders value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EnableApprovalReminders>(value),
    );
  }
}

String _$enableApprovalRemindersHash() =>
    r'b7e3c8702984afbe7f4512ddb71392da11f40a73';

@ProviderFor(disableApprovalReminders)
final disableApprovalRemindersProvider = DisableApprovalRemindersProvider._();

final class DisableApprovalRemindersProvider
    extends
        $FunctionalProvider<
          DisableApprovalReminders,
          DisableApprovalReminders,
          DisableApprovalReminders
        >
    with $Provider<DisableApprovalReminders> {
  DisableApprovalRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'disableApprovalRemindersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$disableApprovalRemindersHash();

  @$internal
  @override
  $ProviderElement<DisableApprovalReminders> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DisableApprovalReminders create(Ref ref) {
    return disableApprovalReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DisableApprovalReminders value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DisableApprovalReminders>(value),
    );
  }
}

String _$disableApprovalRemindersHash() =>
    r'4fdb6eeeef77ef09df868741ba90a6a14848adb3';

/// Whether the reminder is already on in this device. A failure turns into the error of the provider.
// REQ-039

@ProviderFor(approvalRemindersEnabled)
final approvalRemindersEnabledProvider = ApprovalRemindersEnabledProvider._();

/// Whether the reminder is already on in this device. A failure turns into the error of the provider.
// REQ-039

final class ApprovalRemindersEnabledProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the reminder is already on in this device. A failure turns into the error of the provider.
  // REQ-039
  ApprovalRemindersEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approvalRemindersEnabledProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$approvalRemindersEnabledHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return approvalRemindersEnabled(ref);
  }
}

String _$approvalRemindersEnabledHash() =>
    r'e105e8ab9a063ebd3f0d7d9f1d2d6aba55b1b19b';
