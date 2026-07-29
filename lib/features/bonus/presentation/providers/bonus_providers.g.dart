// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bonus_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(bonusRemoteDataSource)
final bonusRemoteDataSourceProvider = BonusRemoteDataSourceProvider._();

final class BonusRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          BonusRemoteDataSource,
          BonusRemoteDataSource,
          BonusRemoteDataSource
        >
    with $Provider<BonusRemoteDataSource> {
  BonusRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bonusRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bonusRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<BonusRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BonusRemoteDataSource create(Ref ref) {
    return bonusRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BonusRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BonusRemoteDataSource>(value),
    );
  }
}

String _$bonusRemoteDataSourceHash() =>
    r'4bd7c03cf1feacd0ea1d1983b84af64ba1e67402';

@ProviderFor(bonusReasonRepository)
final bonusReasonRepositoryProvider = BonusReasonRepositoryProvider._();

final class BonusReasonRepositoryProvider
    extends
        $FunctionalProvider<
          BonusReasonRepository,
          BonusReasonRepository,
          BonusReasonRepository
        >
    with $Provider<BonusReasonRepository> {
  BonusReasonRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bonusReasonRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bonusReasonRepositoryHash();

  @$internal
  @override
  $ProviderElement<BonusReasonRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BonusReasonRepository create(Ref ref) {
    return bonusReasonRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BonusReasonRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BonusReasonRepository>(value),
    );
  }
}

String _$bonusReasonRepositoryHash() =>
    r'37e32bece88e525e5b91d18cb9cf348f0274566c';

@ProviderFor(bonusEntryRepository)
final bonusEntryRepositoryProvider = BonusEntryRepositoryProvider._();

final class BonusEntryRepositoryProvider
    extends
        $FunctionalProvider<
          BonusEntryRepository,
          BonusEntryRepository,
          BonusEntryRepository
        >
    with $Provider<BonusEntryRepository> {
  BonusEntryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bonusEntryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bonusEntryRepositoryHash();

  @$internal
  @override
  $ProviderElement<BonusEntryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BonusEntryRepository create(Ref ref) {
    return bonusEntryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BonusEntryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BonusEntryRepository>(value),
    );
  }
}

String _$bonusEntryRepositoryHash() =>
    r'ab5eb6d007d68ca43bc284df23ce0decc3f039d9';

@ProviderFor(createBonusEntries)
final createBonusEntriesProvider = CreateBonusEntriesProvider._();

final class CreateBonusEntriesProvider
    extends
        $FunctionalProvider<
          CreateBonusEntries,
          CreateBonusEntries,
          CreateBonusEntries
        >
    with $Provider<CreateBonusEntries> {
  CreateBonusEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'createBonusEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$createBonusEntriesHash();

  @$internal
  @override
  $ProviderElement<CreateBonusEntries> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CreateBonusEntries create(Ref ref) {
    return createBonusEntries(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CreateBonusEntries value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CreateBonusEntries>(value),
    );
  }
}

String _$createBonusEntriesHash() =>
    r'4578f95394540d556e7c07bab1caad756cf1f597';

/// Motivos oferecidos — os que aparecem no lançamento.

@ProviderFor(offeredBonusReasons)
final offeredBonusReasonsProvider = OfferedBonusReasonsFamily._();

/// Motivos oferecidos — os que aparecem no lançamento.

final class OfferedBonusReasonsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BonusReason>>,
          List<BonusReason>,
          FutureOr<List<BonusReason>>
        >
    with
        $FutureModifier<List<BonusReason>>,
        $FutureProvider<List<BonusReason>> {
  /// Motivos oferecidos — os que aparecem no lançamento.
  OfferedBonusReasonsProvider._({
    required OfferedBonusReasonsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'offeredBonusReasonsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$offeredBonusReasonsHash();

  @override
  String toString() {
    return r'offeredBonusReasonsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<BonusReason>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BonusReason>> create(Ref ref) {
    final argument = this.argument as String;
    return offeredBonusReasons(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OfferedBonusReasonsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$offeredBonusReasonsHash() =>
    r'b622d0c50bb8f8254e4f812a58d449761a4b376c';

/// Motivos oferecidos — os que aparecem no lançamento.

final class OfferedBonusReasonsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<BonusReason>>, String> {
  OfferedBonusReasonsFamily._()
    : super(
        retry: null,
        name: r'offeredBonusReasonsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Motivos oferecidos — os que aparecem no lançamento.

  OfferedBonusReasonsProvider call(String clubId) =>
      OfferedBonusReasonsProvider._(argument: clubId, from: this);

  @override
  String toString() => r'offeredBonusReasonsProvider';
}

/// Todos os motivos, inclusive os arquivados — para a tela de manutenção.

@ProviderFor(allBonusReasons)
final allBonusReasonsProvider = AllBonusReasonsFamily._();

/// Todos os motivos, inclusive os arquivados — para a tela de manutenção.

final class AllBonusReasonsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BonusReason>>,
          List<BonusReason>,
          FutureOr<List<BonusReason>>
        >
    with
        $FutureModifier<List<BonusReason>>,
        $FutureProvider<List<BonusReason>> {
  /// Todos os motivos, inclusive os arquivados — para a tela de manutenção.
  AllBonusReasonsProvider._({
    required AllBonusReasonsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'allBonusReasonsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$allBonusReasonsHash();

  @override
  String toString() {
    return r'allBonusReasonsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<BonusReason>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BonusReason>> create(Ref ref) {
    final argument = this.argument as String;
    return allBonusReasons(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AllBonusReasonsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$allBonusReasonsHash() => r'c705753394c4611e532d0a452b10ff5336525d2e';

/// Todos os motivos, inclusive os arquivados — para a tela de manutenção.

final class AllBonusReasonsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<BonusReason>>, String> {
  AllBonusReasonsFamily._()
    : super(
        retry: null,
        name: r'allBonusReasonsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Todos os motivos, inclusive os arquivados — para a tela de manutenção.

  AllBonusReasonsProvider call(String clubId) =>
      AllBonusReasonsProvider._(argument: clubId, from: this);

  @override
  String toString() => r'allBonusReasonsProvider';
}

@ProviderFor(clubBonusEntries)
final clubBonusEntriesProvider = ClubBonusEntriesFamily._();

final class ClubBonusEntriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BonusEntry>>,
          List<BonusEntry>,
          FutureOr<List<BonusEntry>>
        >
    with $FutureModifier<List<BonusEntry>>, $FutureProvider<List<BonusEntry>> {
  ClubBonusEntriesProvider._({
    required ClubBonusEntriesFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'clubBonusEntriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubBonusEntriesHash();

  @override
  String toString() {
    return r'clubBonusEntriesProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<BonusEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BonusEntry>> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return clubBonusEntries(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubBonusEntriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubBonusEntriesHash() => r'dc220961a0a7581f861cb9877f5a32d94af9e65f';

final class ClubBonusEntriesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<BonusEntry>>,
          (String, LionsYear)
        > {
  ClubBonusEntriesFamily._()
    : super(
        retry: null,
        name: r'clubBonusEntriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ClubBonusEntriesProvider call(String clubId, LionsYear year) =>
      ClubBonusEntriesProvider._(argument: (clubId, year), from: this);

  @override
  String toString() => r'clubBonusEntriesProvider';
}
