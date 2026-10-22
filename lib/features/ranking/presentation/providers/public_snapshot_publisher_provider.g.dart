// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_snapshot_publisher_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Porta de publicação do snapshot público, nula por padrão.
///
/// Nula nos testes e no demo: o demo monta a página pública na hora. O `main()`
/// liga a publicação real com override, porque este arquivo não pode importar
/// `ranking_providers.dart` sem fechar o ciclo ranking → activities → members.

@ProviderFor(publicSnapshotPublisher)
final publicSnapshotPublisherProvider = PublicSnapshotPublisherProvider._();

/// Porta de publicação do snapshot público, nula por padrão.
///
/// Nula nos testes e no demo: o demo monta a página pública na hora. O `main()`
/// liga a publicação real com override, porque este arquivo não pode importar
/// `ranking_providers.dart` sem fechar o ciclo ranking → activities → members.

final class PublicSnapshotPublisherProvider
    extends
        $FunctionalProvider<
          PublicSnapshotPublisher?,
          PublicSnapshotPublisher?,
          PublicSnapshotPublisher?
        >
    with $Provider<PublicSnapshotPublisher?> {
  /// Porta de publicação do snapshot público, nula por padrão.
  ///
  /// Nula nos testes e no demo: o demo monta a página pública na hora. O `main()`
  /// liga a publicação real com override, porque este arquivo não pode importar
  /// `ranking_providers.dart` sem fechar o ciclo ranking → activities → members.
  PublicSnapshotPublisherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publicSnapshotPublisherProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publicSnapshotPublisherHash();

  @$internal
  @override
  $ProviderElement<PublicSnapshotPublisher?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PublicSnapshotPublisher? create(Ref ref) {
    return publicSnapshotPublisher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PublicSnapshotPublisher? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PublicSnapshotPublisher?>(value),
    );
  }
}

String _$publicSnapshotPublisherHash() =>
    r'1e91c9e54ad3deea8107a00bfc17472f2d93806f';

/// Porta do `ensure` do snapshot público, nula por padrão como a de publicar.
///
/// Nula nos testes e no demo; o `main()` liga a publicação real com override.

@ProviderFor(publicSnapshotEnsurer)
final publicSnapshotEnsurerProvider = PublicSnapshotEnsurerProvider._();

/// Porta do `ensure` do snapshot público, nula por padrão como a de publicar.
///
/// Nula nos testes e no demo; o `main()` liga a publicação real com override.

final class PublicSnapshotEnsurerProvider
    extends
        $FunctionalProvider<
          PublicSnapshotEnsurer?,
          PublicSnapshotEnsurer?,
          PublicSnapshotEnsurer?
        >
    with $Provider<PublicSnapshotEnsurer?> {
  /// Porta do `ensure` do snapshot público, nula por padrão como a de publicar.
  ///
  /// Nula nos testes e no demo; o `main()` liga a publicação real com override.
  PublicSnapshotEnsurerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publicSnapshotEnsurerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publicSnapshotEnsurerHash();

  @$internal
  @override
  $ProviderElement<PublicSnapshotEnsurer?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PublicSnapshotEnsurer? create(Ref ref) {
    return publicSnapshotEnsurer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PublicSnapshotEnsurer? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PublicSnapshotEnsurer?>(value),
    );
  }
}

String _$publicSnapshotEnsurerHash() =>
    r'bfdcdac8a09b8b09720dfca11c8d7644b2bc51e6';
