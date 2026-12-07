// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'location_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(httpClient)
final httpClientProvider = HttpClientProvider._();

final class HttpClientProvider
    extends $FunctionalProvider<http.Client, http.Client, http.Client>
    with $Provider<http.Client> {
  HttpClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'httpClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$httpClientHash();

  @$internal
  @override
  $ProviderElement<http.Client> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  http.Client create(Ref ref) {
    return httpClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(http.Client value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<http.Client>(value),
    );
  }
}

String _$httpClientHash() => r'7ec49beae0f15115de79f9aa98dbd250130e26d8';

@ProviderFor(viaCepRemoteDataSource)
final viaCepRemoteDataSourceProvider = ViaCepRemoteDataSourceProvider._();

final class ViaCepRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ViaCepRemoteDataSource,
          ViaCepRemoteDataSource,
          ViaCepRemoteDataSource
        >
    with $Provider<ViaCepRemoteDataSource> {
  ViaCepRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'viaCepRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$viaCepRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ViaCepRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ViaCepRemoteDataSource create(Ref ref) {
    return viaCepRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ViaCepRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ViaCepRemoteDataSource>(value),
    );
  }
}

String _$viaCepRemoteDataSourceHash() =>
    r'841b98c227ebdb3cbc8998f0d993a02ca286bdc0';

@ProviderFor(zipCodeRepository)
final zipCodeRepositoryProvider = ZipCodeRepositoryProvider._();

final class ZipCodeRepositoryProvider
    extends
        $FunctionalProvider<
          ZipCodeRepository,
          ZipCodeRepository,
          ZipCodeRepository
        >
    with $Provider<ZipCodeRepository> {
  ZipCodeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'zipCodeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$zipCodeRepositoryHash();

  @$internal
  @override
  $ProviderElement<ZipCodeRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ZipCodeRepository create(Ref ref) {
    return zipCodeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ZipCodeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ZipCodeRepository>(value),
    );
  }
}

String _$zipCodeRepositoryHash() => r'322c0bbe89f3177c4e8b897422115fd75afb4b65';

@ProviderFor(findCityByZipCode)
final findCityByZipCodeProvider = FindCityByZipCodeProvider._();

final class FindCityByZipCodeProvider
    extends
        $FunctionalProvider<
          FindCityByZipCode,
          FindCityByZipCode,
          FindCityByZipCode
        >
    with $Provider<FindCityByZipCode> {
  FindCityByZipCodeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'findCityByZipCodeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$findCityByZipCodeHash();

  @$internal
  @override
  $ProviderElement<FindCityByZipCode> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FindCityByZipCode create(Ref ref) {
    return findCityByZipCode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FindCityByZipCode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FindCityByZipCode>(value),
    );
  }
}

String _$findCityByZipCodeHash() => r'6976d415080fe5810fe07721f5d39ecd7cc798f9';
