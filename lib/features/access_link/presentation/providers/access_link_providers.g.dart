// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'access_link_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(accessLinkRemoteDataSource)
final accessLinkRemoteDataSourceProvider = AccessLinkRemoteDataSourceProvider._();

final class AccessLinkRemoteDataSourceProvider
    extends $FunctionalProvider<AccessLinkRemoteDataSource, AccessLinkRemoteDataSource, AccessLinkRemoteDataSource>
    with $Provider<AccessLinkRemoteDataSource> {
  AccessLinkRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accessLinkRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accessLinkRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<AccessLinkRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccessLinkRemoteDataSource create(Ref ref) {
    return accessLinkRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccessLinkRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccessLinkRemoteDataSource>(value),
    );
  }
}

String _$accessLinkRemoteDataSourceHash() => r'2f69224daba95e038d141f9f8ac9c2415f619e91';

@ProviderFor(accessLinkRepository)
final accessLinkRepositoryProvider = AccessLinkRepositoryProvider._();

final class AccessLinkRepositoryProvider
    extends $FunctionalProvider<AccessLinkRepository, AccessLinkRepository, AccessLinkRepository>
    with $Provider<AccessLinkRepository> {
  AccessLinkRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accessLinkRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accessLinkRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccessLinkRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccessLinkRepository create(Ref ref) {
    return accessLinkRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccessLinkRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccessLinkRepository>(value),
    );
  }
}

String _$accessLinkRepositoryHash() => r'485eaafb19472c5c5d0e0485cc7ca41107c9e52b';

@ProviderFor(issueAccessLink)
final issueAccessLinkProvider = IssueAccessLinkProvider._();

final class IssueAccessLinkProvider extends $FunctionalProvider<IssueAccessLink, IssueAccessLink, IssueAccessLink>
    with $Provider<IssueAccessLink> {
  IssueAccessLinkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'issueAccessLinkProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$issueAccessLinkHash();

  @$internal
  @override
  $ProviderElement<IssueAccessLink> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  IssueAccessLink create(Ref ref) {
    return issueAccessLink(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IssueAccessLink value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IssueAccessLink>(value),
    );
  }
}

String _$issueAccessLinkHash() => r'a3b355028a0f8d812c8e16f931a8acb72660c38a';
