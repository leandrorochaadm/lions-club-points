// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_poll_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(activityPollRemoteDataSource)
final activityPollRemoteDataSourceProvider = ActivityPollRemoteDataSourceProvider._();

final class ActivityPollRemoteDataSourceProvider
    extends
        $FunctionalProvider<ActivityPollRemoteDataSource, ActivityPollRemoteDataSource, ActivityPollRemoteDataSource>
    with $Provider<ActivityPollRemoteDataSource> {
  ActivityPollRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityPollRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityPollRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ActivityPollRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActivityPollRemoteDataSource create(Ref ref) {
    return activityPollRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivityPollRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivityPollRemoteDataSource>(value),
    );
  }
}

String _$activityPollRemoteDataSourceHash() => r'3fb4abf714b51e1ceb34ad8f31f42761e9c4d54a';

@ProviderFor(activityPollRepository)
final activityPollRepositoryProvider = ActivityPollRepositoryProvider._();

final class ActivityPollRepositoryProvider
    extends $FunctionalProvider<ActivityPollRepository, ActivityPollRepository, ActivityPollRepository>
    with $Provider<ActivityPollRepository> {
  ActivityPollRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityPollRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityPollRepositoryHash();

  @$internal
  @override
  $ProviderElement<ActivityPollRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ActivityPollRepository create(Ref ref) {
    return activityPollRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivityPollRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivityPollRepository>(value),
    );
  }
}

String _$activityPollRepositoryHash() => r'aae9217919070cd86fa04bc45b7b6dbd1c50d4f5';

@ProviderFor(saveActivityWithPoll)
final saveActivityWithPollProvider = SaveActivityWithPollProvider._();

final class SaveActivityWithPollProvider
    extends $FunctionalProvider<SaveActivityWithPoll, SaveActivityWithPoll, SaveActivityWithPoll>
    with $Provider<SaveActivityWithPoll> {
  SaveActivityWithPollProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'saveActivityWithPollProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$saveActivityWithPollHash();

  @$internal
  @override
  $ProviderElement<SaveActivityWithPoll> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SaveActivityWithPoll create(Ref ref) {
    return saveActivityWithPoll(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SaveActivityWithPoll value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SaveActivityWithPoll>(value),
    );
  }
}

String _$saveActivityWithPollHash() => r'b7f06bd6880ab93bf9d5532b6d6940eb4c909bd3';
