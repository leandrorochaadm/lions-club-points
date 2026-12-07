// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'poll_result_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pollResultRemoteDataSource)
final pollResultRemoteDataSourceProvider =
    PollResultRemoteDataSourceProvider._();

final class PollResultRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          PollResultRemoteDataSource,
          PollResultRemoteDataSource,
          PollResultRemoteDataSource
        >
    with $Provider<PollResultRemoteDataSource> {
  PollResultRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pollResultRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pollResultRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<PollResultRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PollResultRemoteDataSource create(Ref ref) {
    return pollResultRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PollResultRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PollResultRemoteDataSource>(value),
    );
  }
}

String _$pollResultRemoteDataSourceHash() =>
    r'ab4078eb66d984ce7a838cdb2e617b08738b7c81';

@ProviderFor(pollResultRepository)
final pollResultRepositoryProvider = PollResultRepositoryProvider._();

final class PollResultRepositoryProvider
    extends
        $FunctionalProvider<
          PollResultRepository,
          PollResultRepository,
          PollResultRepository
        >
    with $Provider<PollResultRepository> {
  PollResultRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pollResultRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pollResultRepositoryHash();

  @$internal
  @override
  $ProviderElement<PollResultRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PollResultRepository create(Ref ref) {
    return pollResultRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PollResultRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PollResultRepository>(value),
    );
  }
}

String _$pollResultRepositoryHash() =>
    r'782df827795e2f2dbae5786486be46f585ddfbd3';

@ProviderFor(getPollResult)
final getPollResultProvider = GetPollResultProvider._();

final class GetPollResultProvider
    extends $FunctionalProvider<GetPollResult, GetPollResult, GetPollResult>
    with $Provider<GetPollResult> {
  GetPollResultProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getPollResultProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getPollResultHash();

  @$internal
  @override
  $ProviderElement<GetPollResult> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetPollResult create(Ref ref) {
    return getPollResult(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetPollResult value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetPollResult>(value),
    );
  }
}

String _$getPollResultHash() => r'c1c2c59ab63f6496de56d534dbfd665cbc1efc6c';

@ProviderFor(markPollResponse)
final markPollResponseProvider = MarkPollResponseProvider._();

final class MarkPollResponseProvider
    extends
        $FunctionalProvider<
          MarkPollResponse,
          MarkPollResponse,
          MarkPollResponse
        >
    with $Provider<MarkPollResponse> {
  MarkPollResponseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'markPollResponseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$markPollResponseHash();

  @$internal
  @override
  $ProviderElement<MarkPollResponse> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MarkPollResponse create(Ref ref) {
    return markPollResponse(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MarkPollResponse value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MarkPollResponse>(value),
    );
  }
}

String _$markPollResponseHash() => r'be4278f9d4d21d5781767a02d5daae5144fc9837';

/// Answers of every active member to the poll of the activity, for the board.
// REQ-067

@ProviderFor(pollResult)
final pollResultProvider = PollResultFamily._();

/// Answers of every active member to the poll of the activity, for the board.
// REQ-067

final class PollResultProvider
    extends
        $FunctionalProvider<
          AsyncValue<PollResult>,
          PollResult,
          FutureOr<PollResult>
        >
    with $FutureModifier<PollResult>, $FutureProvider<PollResult> {
  /// Answers of every active member to the poll of the activity, for the board.
  // REQ-067
  PollResultProvider._({
    required PollResultFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'pollResultProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pollResultHash();

  @override
  String toString() {
    return r'pollResultProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PollResult> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<PollResult> create(Ref ref) {
    final argument = this.argument as String;
    return pollResult(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PollResultProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pollResultHash() => r'24c039c24417fb705ea2e22d6ecc80068435a075';

/// Answers of every active member to the poll of the activity, for the board.
// REQ-067

final class PollResultFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PollResult>, String> {
  PollResultFamily._()
    : super(
        retry: null,
        name: r'pollResultProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Answers of every active member to the poll of the activity, for the board.
  // REQ-067

  PollResultProvider call(String activityId) =>
      PollResultProvider._(argument: activityId, from: this);

  @override
  String toString() => r'pollResultProvider';
}
