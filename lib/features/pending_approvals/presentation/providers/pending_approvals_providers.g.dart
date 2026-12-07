// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'pending_approvals_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(getPendingApprovals)
final getPendingApprovalsProvider = GetPendingApprovalsProvider._();

final class GetPendingApprovalsProvider
    extends
        $FunctionalProvider<
          GetPendingApprovals,
          GetPendingApprovals,
          GetPendingApprovals
        >
    with $Provider<GetPendingApprovals> {
  GetPendingApprovalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getPendingApprovalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getPendingApprovalsHash();

  @$internal
  @override
  $ProviderElement<GetPendingApprovals> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GetPendingApprovals create(Ref ref) {
    return getPendingApprovals(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetPendingApprovals value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetPendingApprovals>(value),
    );
  }
}

String _$getPendingApprovalsHash() =>
    r'055203095079903a13455bf34109cc3701db1b83';

@ProviderFor(pendingApprovals)
final pendingApprovalsProvider = PendingApprovalsProvider._();

final class PendingApprovalsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PendingApprovals>,
          PendingApprovals,
          FutureOr<PendingApprovals>
        >
    with $FutureModifier<PendingApprovals>, $FutureProvider<PendingApprovals> {
  PendingApprovalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingApprovalsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingApprovalsHash();

  @$internal
  @override
  $FutureProviderElement<PendingApprovals> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PendingApprovals> create(Ref ref) {
    return pendingApprovals(ref);
  }
}

String _$pendingApprovalsHash() => r'00e11f98fcd3ef0967cdeb99d0d8b05d636092f9';
