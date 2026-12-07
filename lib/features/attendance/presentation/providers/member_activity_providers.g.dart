// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'member_activity_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(memberActivityRemoteDataSource)
final memberActivityRemoteDataSourceProvider =
    MemberActivityRemoteDataSourceProvider._();

final class MemberActivityRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          MemberActivityRemoteDataSource,
          MemberActivityRemoteDataSource,
          MemberActivityRemoteDataSource
        >
    with $Provider<MemberActivityRemoteDataSource> {
  MemberActivityRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberActivityRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberActivityRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MemberActivityRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberActivityRemoteDataSource create(Ref ref) {
    return memberActivityRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberActivityRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberActivityRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$memberActivityRemoteDataSourceHash() =>
    r'8917ac973453b4fb22af0ea4ecd6d07593108712';

@ProviderFor(memberActivityRepository)
final memberActivityRepositoryProvider = MemberActivityRepositoryProvider._();

final class MemberActivityRepositoryProvider
    extends
        $FunctionalProvider<
          MemberActivityRepository,
          MemberActivityRepository,
          MemberActivityRepository
        >
    with $Provider<MemberActivityRepository> {
  MemberActivityRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberActivityRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberActivityRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberActivityRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberActivityRepository create(Ref ref) {
    return memberActivityRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberActivityRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberActivityRepository>(value),
    );
  }
}

String _$memberActivityRepositoryHash() =>
    r'23711ea76d77b0e8048b6c14a8d1ec36a00773d1';

@ProviderFor(listMemberActivities)
final listMemberActivitiesProvider = ListMemberActivitiesProvider._();

final class ListMemberActivitiesProvider
    extends
        $FunctionalProvider<
          ListMemberActivities,
          ListMemberActivities,
          ListMemberActivities
        >
    with $Provider<ListMemberActivities> {
  ListMemberActivitiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'listMemberActivitiesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listMemberActivitiesHash();

  @$internal
  @override
  $ProviderElement<ListMemberActivities> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ListMemberActivities create(Ref ref) {
    return listMemberActivities(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListMemberActivities value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListMemberActivities>(value),
    );
  }
}

String _$listMemberActivitiesHash() =>
    r'd89fe0ce35285a45493529d2699ec7c52e2d0128';

@ProviderFor(memberActivities)
final memberActivitiesProvider = MemberActivitiesProvider._();

final class MemberActivitiesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MemberActivity>>,
          List<MemberActivity>,
          FutureOr<List<MemberActivity>>
        >
    with
        $FutureModifier<List<MemberActivity>>,
        $FutureProvider<List<MemberActivity>> {
  MemberActivitiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberActivitiesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberActivitiesHash();

  @$internal
  @override
  $FutureProviderElement<List<MemberActivity>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MemberActivity>> create(Ref ref) {
    return memberActivities(ref);
  }
}

String _$memberActivitiesHash() => r'5e1ade4f7a423a71de5e0503f8531f5afa4987fb';
