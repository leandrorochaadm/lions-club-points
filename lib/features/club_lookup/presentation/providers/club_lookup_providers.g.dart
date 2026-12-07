// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'club_lookup_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(clubLookupRemoteDataSource)
final clubLookupRemoteDataSourceProvider =
    ClubLookupRemoteDataSourceProvider._();

final class ClubLookupRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ClubLookupRemoteDataSource,
          ClubLookupRemoteDataSource,
          ClubLookupRemoteDataSource
        >
    with $Provider<ClubLookupRemoteDataSource> {
  ClubLookupRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubLookupRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubLookupRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ClubLookupRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClubLookupRemoteDataSource create(Ref ref) {
    return clubLookupRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClubLookupRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClubLookupRemoteDataSource>(value),
    );
  }
}

String _$clubLookupRemoteDataSourceHash() =>
    r'627972ac9c4d080e86e6141c5857f64b4f71c8e8';

@ProviderFor(clubLookupRepository)
final clubLookupRepositoryProvider = ClubLookupRepositoryProvider._();

final class ClubLookupRepositoryProvider
    extends
        $FunctionalProvider<
          ClubLookupRepository,
          ClubLookupRepository,
          ClubLookupRepository
        >
    with $Provider<ClubLookupRepository> {
  ClubLookupRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubLookupRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubLookupRepositoryHash();

  @$internal
  @override
  $ProviderElement<ClubLookupRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClubLookupRepository create(Ref ref) {
    return clubLookupRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClubLookupRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClubLookupRepository>(value),
    );
  }
}

String _$clubLookupRepositoryHash() =>
    r'4758cbf05ec65eacbb07af173bb48d0ee68a1205';

@ProviderFor(findCityClubs)
final findCityClubsProvider = FindCityClubsProvider._();

final class FindCityClubsProvider
    extends $FunctionalProvider<FindCityClubs, FindCityClubs, FindCityClubs>
    with $Provider<FindCityClubs> {
  FindCityClubsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'findCityClubsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$findCityClubsHash();

  @$internal
  @override
  $ProviderElement<FindCityClubs> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FindCityClubs create(Ref ref) {
    return findCityClubs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FindCityClubs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FindCityClubs>(value),
    );
  }
}

String _$findCityClubsHash() => r'1bd6393b836306ac192c75e99d128d98691e1e40';

@ProviderFor(cityClubs)
final cityClubsProvider = CityClubsFamily._();

final class CityClubsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CityClub>>,
          List<CityClub>,
          FutureOr<List<CityClub>>
        >
    with $FutureModifier<List<CityClub>>, $FutureProvider<List<CityClub>> {
  CityClubsProvider._({
    required CityClubsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'cityClubsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$cityClubsHash();

  @override
  String toString() {
    return r'cityClubsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<CityClub>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CityClub>> create(Ref ref) {
    final argument = this.argument as String;
    return cityClubs(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CityClubsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$cityClubsHash() => r'1aa1d561bbc00a886f40c0e3d07a6bba79c44ef4';

final class CityClubsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<CityClub>>, String> {
  CityClubsFamily._()
    : super(
        retry: null,
        name: r'cityClubsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CityClubsProvider call(String cityIbgeCode) =>
      CityClubsProvider._(argument: cityIbgeCode, from: this);

  @override
  String toString() => r'cityClubsProvider';
}
