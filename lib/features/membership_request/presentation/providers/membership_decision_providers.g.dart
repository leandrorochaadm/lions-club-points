// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'membership_decision_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(membershipDecisionRemoteDataSource)
final membershipDecisionRemoteDataSourceProvider =
    MembershipDecisionRemoteDataSourceProvider._();

final class MembershipDecisionRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          MembershipDecisionRemoteDataSource,
          MembershipDecisionRemoteDataSource,
          MembershipDecisionRemoteDataSource
        >
    with $Provider<MembershipDecisionRemoteDataSource> {
  MembershipDecisionRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'membershipDecisionRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$membershipDecisionRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<MembershipDecisionRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MembershipDecisionRemoteDataSource create(Ref ref) {
    return membershipDecisionRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MembershipDecisionRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MembershipDecisionRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$membershipDecisionRemoteDataSourceHash() =>
    r'77336a1e38e5f50044e7d067fd40051507e468b9';

@ProviderFor(membershipDecisionRepository)
final membershipDecisionRepositoryProvider =
    MembershipDecisionRepositoryProvider._();

final class MembershipDecisionRepositoryProvider
    extends
        $FunctionalProvider<
          MembershipDecisionRepository,
          MembershipDecisionRepository,
          MembershipDecisionRepository
        >
    with $Provider<MembershipDecisionRepository> {
  MembershipDecisionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'membershipDecisionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$membershipDecisionRepositoryHash();

  @$internal
  @override
  $ProviderElement<MembershipDecisionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MembershipDecisionRepository create(Ref ref) {
    return membershipDecisionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MembershipDecisionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MembershipDecisionRepository>(value),
    );
  }
}

String _$membershipDecisionRepositoryHash() =>
    r'3b632c6cc90b9dbb0ca6f8385059cef34d1b9337';

@ProviderFor(pendingMembershipRequests)
final pendingMembershipRequestsProvider = PendingMembershipRequestsProvider._();

final class PendingMembershipRequestsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MembershipRequest>>,
          List<MembershipRequest>,
          FutureOr<List<MembershipRequest>>
        >
    with
        $FutureModifier<List<MembershipRequest>>,
        $FutureProvider<List<MembershipRequest>> {
  PendingMembershipRequestsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingMembershipRequestsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingMembershipRequestsHash();

  @$internal
  @override
  $FutureProviderElement<List<MembershipRequest>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MembershipRequest>> create(Ref ref) {
    return pendingMembershipRequests(ref);
  }
}

String _$pendingMembershipRequestsHash() =>
    r'e8af897b56b7e75a3f2585bc25df92167a8c94cc';

@ProviderFor(approveMembershipRequest)
final approveMembershipRequestProvider = ApproveMembershipRequestProvider._();

final class ApproveMembershipRequestProvider
    extends
        $FunctionalProvider<
          ApproveMembershipRequest,
          ApproveMembershipRequest,
          ApproveMembershipRequest
        >
    with $Provider<ApproveMembershipRequest> {
  ApproveMembershipRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'approveMembershipRequestProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$approveMembershipRequestHash();

  @$internal
  @override
  $ProviderElement<ApproveMembershipRequest> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ApproveMembershipRequest create(Ref ref) {
    return approveMembershipRequest(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApproveMembershipRequest value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApproveMembershipRequest>(value),
    );
  }
}

String _$approveMembershipRequestHash() =>
    r'448dcf5a8941b2869d2b1b04f7731005b89fe077';

@ProviderFor(rejectMembershipRequest)
final rejectMembershipRequestProvider = RejectMembershipRequestProvider._();

final class RejectMembershipRequestProvider
    extends
        $FunctionalProvider<
          RejectMembershipRequest,
          RejectMembershipRequest,
          RejectMembershipRequest
        >
    with $Provider<RejectMembershipRequest> {
  RejectMembershipRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rejectMembershipRequestProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rejectMembershipRequestHash();

  @$internal
  @override
  $ProviderElement<RejectMembershipRequest> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RejectMembershipRequest create(Ref ref) {
    return rejectMembershipRequest(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RejectMembershipRequest value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RejectMembershipRequest>(value),
    );
  }
}

String _$rejectMembershipRequestHash() =>
    r'ce7856c122040b70dc7b0f6b9fc7a192377ea69c';
