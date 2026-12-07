// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'poll_response_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pollResponseRemoteDataSource)
final pollResponseRemoteDataSourceProvider =
    PollResponseRemoteDataSourceProvider._();

final class PollResponseRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          PollResponseRemoteDataSource,
          PollResponseRemoteDataSource,
          PollResponseRemoteDataSource
        >
    with $Provider<PollResponseRemoteDataSource> {
  PollResponseRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pollResponseRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pollResponseRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<PollResponseRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PollResponseRemoteDataSource create(Ref ref) {
    return pollResponseRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PollResponseRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PollResponseRemoteDataSource>(value),
    );
  }
}

String _$pollResponseRemoteDataSourceHash() =>
    r'af62236cdcdd9fa33a42c5c9d3244d996bd480b7';

@ProviderFor(pollResponseRepository)
final pollResponseRepositoryProvider = PollResponseRepositoryProvider._();

final class PollResponseRepositoryProvider
    extends
        $FunctionalProvider<
          PollResponseRepository,
          PollResponseRepository,
          PollResponseRepository
        >
    with $Provider<PollResponseRepository> {
  PollResponseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pollResponseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pollResponseRepositoryHash();

  @$internal
  @override
  $ProviderElement<PollResponseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PollResponseRepository create(Ref ref) {
    return pollResponseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PollResponseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PollResponseRepository>(value),
    );
  }
}

String _$pollResponseRepositoryHash() =>
    r'443de9e758790fb3e024bbecac2d6fe13ce0693e';

@ProviderFor(answerActivityPoll)
final answerActivityPollProvider = AnswerActivityPollProvider._();

final class AnswerActivityPollProvider
    extends
        $FunctionalProvider<
          AnswerActivityPoll,
          AnswerActivityPoll,
          AnswerActivityPoll
        >
    with $Provider<AnswerActivityPoll> {
  AnswerActivityPollProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'answerActivityPollProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$answerActivityPollHash();

  @$internal
  @override
  $ProviderElement<AnswerActivityPoll> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnswerActivityPoll create(Ref ref) {
    return answerActivityPoll(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnswerActivityPoll value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnswerActivityPoll>(value),
    );
  }
}

String _$answerActivityPollHash() =>
    r'177f5c33a6d42f7bcc7901e3128f1b910f5f455c';

/// Saved answer of the signed-in member to the poll of the activity; null before answering.
// REQ-062

@ProviderFor(myPollResponse)
final myPollResponseProvider = MyPollResponseFamily._();

/// Saved answer of the signed-in member to the poll of the activity; null before answering.
// REQ-062

final class MyPollResponseProvider
    extends
        $FunctionalProvider<
          AsyncValue<PollResponse?>,
          PollResponse?,
          FutureOr<PollResponse?>
        >
    with $FutureModifier<PollResponse?>, $FutureProvider<PollResponse?> {
  /// Saved answer of the signed-in member to the poll of the activity; null before answering.
  // REQ-062
  MyPollResponseProvider._({
    required MyPollResponseFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'myPollResponseProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$myPollResponseHash();

  @override
  String toString() {
    return r'myPollResponseProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PollResponse?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PollResponse?> create(Ref ref) {
    final argument = this.argument as String;
    return myPollResponse(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MyPollResponseProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$myPollResponseHash() => r'e6c27b91e6bc159d991da2383ac1409204a0c655';

/// Saved answer of the signed-in member to the poll of the activity; null before answering.
// REQ-062

final class MyPollResponseFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PollResponse?>, String> {
  MyPollResponseFamily._()
    : super(
        retry: null,
        name: r'myPollResponseProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Saved answer of the signed-in member to the poll of the activity; null before answering.
  // REQ-062

  MyPollResponseProvider call(String activityId) =>
      MyPollResponseProvider._(argument: activityId, from: this);

  @override
  String toString() => r'myPollResponseProvider';
}
