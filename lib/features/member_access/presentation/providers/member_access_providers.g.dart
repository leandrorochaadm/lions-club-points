// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_access_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(memberAccessRemoteDataSource)
final memberAccessRemoteDataSourceProvider = MemberAccessRemoteDataSourceProvider._();

final class MemberAccessRemoteDataSourceProvider
    extends
        $FunctionalProvider<MemberAccessRemoteDataSource, MemberAccessRemoteDataSource, MemberAccessRemoteDataSource>
    with $Provider<MemberAccessRemoteDataSource> {
  MemberAccessRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberAccessRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberAccessRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MemberAccessRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberAccessRemoteDataSource create(Ref ref) {
    return memberAccessRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberAccessRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberAccessRemoteDataSource>(value),
    );
  }
}

String _$memberAccessRemoteDataSourceHash() => r'062afeb18e3a8b22ba643cab39280b21e0345b31';

@ProviderFor(memberAccessRepository)
final memberAccessRepositoryProvider = MemberAccessRepositoryProvider._();

final class MemberAccessRepositoryProvider
    extends $FunctionalProvider<MemberAccessRepository, MemberAccessRepository, MemberAccessRepository>
    with $Provider<MemberAccessRepository> {
  MemberAccessRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberAccessRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberAccessRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberAccessRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberAccessRepository create(Ref ref) {
    return memberAccessRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberAccessRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberAccessRepository>(value),
    );
  }
}

String _$memberAccessRepositoryHash() => r'cdfa113742cff4beb8d38339f13b4c5aa26c3e55';

@ProviderFor(myMemberAccess)
final myMemberAccessProvider = MyMemberAccessProvider._();

final class MyMemberAccessProvider
    extends $FunctionalProvider<AsyncValue<MemberAccess?>, MemberAccess?, FutureOr<MemberAccess?>>
    with $FutureModifier<MemberAccess?>, $FutureProvider<MemberAccess?> {
  MyMemberAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myMemberAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myMemberAccessHash();

  @$internal
  @override
  $FutureProviderElement<MemberAccess?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MemberAccess?> create(Ref ref) {
    return myMemberAccess(ref);
  }
}

String _$myMemberAccessHash() => r'3a41e4d1a5b5c797ddbaf62abdc63b3bb3d1c625';

@ProviderFor(memberAccessDeletionRepository)
final memberAccessDeletionRepositoryProvider = MemberAccessDeletionRepositoryProvider._();

final class MemberAccessDeletionRepositoryProvider
    extends
        $FunctionalProvider<
          MemberAccessDeletionRepository,
          MemberAccessDeletionRepository,
          MemberAccessDeletionRepository
        >
    with $Provider<MemberAccessDeletionRepository> {
  MemberAccessDeletionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memberAccessDeletionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memberAccessDeletionRepositoryHash();

  @$internal
  @override
  $ProviderElement<MemberAccessDeletionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MemberAccessDeletionRepository create(Ref ref) {
    return memberAccessDeletionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemberAccessDeletionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemberAccessDeletionRepository>(
        value,
      ),
    );
  }
}

String _$memberAccessDeletionRepositoryHash() => r'08df8531d34b543f89246c5cdbb156c9a48ddbf5';

@ProviderFor(deleteMyMemberAccess)
final deleteMyMemberAccessProvider = DeleteMyMemberAccessProvider._();

final class DeleteMyMemberAccessProvider
    extends $FunctionalProvider<DeleteMyMemberAccess, DeleteMyMemberAccess, DeleteMyMemberAccess>
    with $Provider<DeleteMyMemberAccess> {
  DeleteMyMemberAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deleteMyMemberAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deleteMyMemberAccessHash();

  @$internal
  @override
  $ProviderElement<DeleteMyMemberAccess> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeleteMyMemberAccess create(Ref ref) {
    return deleteMyMemberAccess(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeleteMyMemberAccess value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeleteMyMemberAccess>(value),
    );
  }
}

String _$deleteMyMemberAccessHash() => r'06e01f47165cb1c7e84990fb100b11828256c55f';
