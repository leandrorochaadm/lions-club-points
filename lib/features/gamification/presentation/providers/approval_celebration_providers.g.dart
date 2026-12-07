// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'approval_celebration_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The approved attendances seen on this device; overridden in tests.
// REQ-080

@ProviderFor(seenApprovalRepository)
final seenApprovalRepositoryProvider = SeenApprovalRepositoryProvider._();

/// The approved attendances seen on this device; overridden in tests.
// REQ-080

final class SeenApprovalRepositoryProvider
    extends
        $FunctionalProvider<
          SeenApprovalRepository,
          SeenApprovalRepository,
          SeenApprovalRepository
        >
    with $Provider<SeenApprovalRepository> {
  /// The approved attendances seen on this device; overridden in tests.
  // REQ-080
  SeenApprovalRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seenApprovalRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seenApprovalRepositoryHash();

  @$internal
  @override
  $ProviderElement<SeenApprovalRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SeenApprovalRepository create(Ref ref) {
    return seenApprovalRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SeenApprovalRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SeenApprovalRepository>(value),
    );
  }
}

String _$seenApprovalRepositoryHash() =>
    r'f54b1f901f40127dde970b382061cc18c8441242';

@ProviderFor(checkApprovalCelebration)
final checkApprovalCelebrationProvider = CheckApprovalCelebrationProvider._();

final class CheckApprovalCelebrationProvider
    extends
        $FunctionalProvider<
          CheckApprovalCelebration,
          CheckApprovalCelebration,
          CheckApprovalCelebration
        >
    with $Provider<CheckApprovalCelebration> {
  CheckApprovalCelebrationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkApprovalCelebrationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkApprovalCelebrationHash();

  @$internal
  @override
  $ProviderElement<CheckApprovalCelebration> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckApprovalCelebration create(Ref ref) {
    return checkApprovalCelebration(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckApprovalCelebration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckApprovalCelebration>(value),
    );
  }
}

String _$checkApprovalCelebrationHash() =>
    r'0636f9aec4f9e09c113b61bc70a31df10a0f99a5';
