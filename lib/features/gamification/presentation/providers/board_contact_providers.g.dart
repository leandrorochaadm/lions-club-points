// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'board_contact_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(boardContactRemoteDataSource)
final boardContactRemoteDataSourceProvider =
    BoardContactRemoteDataSourceProvider._();

final class BoardContactRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          BoardContactRemoteDataSource,
          BoardContactRemoteDataSource,
          BoardContactRemoteDataSource
        >
    with $Provider<BoardContactRemoteDataSource> {
  BoardContactRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'boardContactRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$boardContactRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<BoardContactRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BoardContactRemoteDataSource create(Ref ref) {
    return boardContactRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BoardContactRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BoardContactRemoteDataSource>(value),
    );
  }
}

String _$boardContactRemoteDataSourceHash() =>
    r'0e9302bc27960f9fbc7e2bc30d2a1ec8bebf19ab';

@ProviderFor(boardContactRepository)
final boardContactRepositoryProvider = BoardContactRepositoryProvider._();

final class BoardContactRepositoryProvider
    extends
        $FunctionalProvider<
          BoardContactRepository,
          BoardContactRepository,
          BoardContactRepository
        >
    with $Provider<BoardContactRepository> {
  BoardContactRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'boardContactRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$boardContactRepositoryHash();

  @$internal
  @override
  $ProviderElement<BoardContactRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BoardContactRepository create(Ref ref) {
    return boardContactRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BoardContactRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BoardContactRepository>(value),
    );
  }
}

String _$boardContactRepositoryHash() =>
    r'5d789564f34e2c9263b5ebbb333e43273d9b75ce';

/// The board of the year of the signed-in member's club who has a WhatsApp.
// REQ-087

@ProviderFor(boardContacts)
final boardContactsProvider = BoardContactsProvider._();

/// The board of the year of the signed-in member's club who has a WhatsApp.
// REQ-087

final class BoardContactsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BoardContact>>,
          List<BoardContact>,
          FutureOr<List<BoardContact>>
        >
    with
        $FutureModifier<List<BoardContact>>,
        $FutureProvider<List<BoardContact>> {
  /// The board of the year of the signed-in member's club who has a WhatsApp.
  // REQ-087
  BoardContactsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'boardContactsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$boardContactsHash();

  @$internal
  @override
  $FutureProviderElement<List<BoardContact>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BoardContact>> create(Ref ref) {
    return boardContacts(ref);
  }
}

String _$boardContactsHash() => r'29ac8274627bd759f811c572cb84b98a76a2f14a';
