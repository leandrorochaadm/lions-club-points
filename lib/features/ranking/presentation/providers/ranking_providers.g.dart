// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'ranking_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(rankingRemoteDataSource)
final rankingRemoteDataSourceProvider = RankingRemoteDataSourceProvider._();

final class RankingRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          RankingRemoteDataSource,
          RankingRemoteDataSource,
          RankingRemoteDataSource
        >
    with $Provider<RankingRemoteDataSource> {
  RankingRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rankingRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rankingRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<RankingRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RankingRemoteDataSource create(Ref ref) {
    return rankingRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RankingRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RankingRemoteDataSource>(value),
    );
  }
}

String _$rankingRemoteDataSourceHash() =>
    r'4797b159bc65327cf311c5ad8e1b850bddc03c56';

@ProviderFor(rankingRepository)
final rankingRepositoryProvider = RankingRepositoryProvider._();

final class RankingRepositoryProvider
    extends
        $FunctionalProvider<
          RankingRepository,
          RankingRepository,
          RankingRepository
        >
    with $Provider<RankingRepository> {
  RankingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rankingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rankingRepositoryHash();

  @$internal
  @override
  $ProviderElement<RankingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RankingRepository create(Ref ref) {
    return rankingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RankingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RankingRepository>(value),
    );
  }
}

String _$rankingRepositoryHash() => r'08b1f608f0f6efb0ad4c6177114e5a70057bd737';

@ProviderFor(buildShareText)
final buildShareTextProvider = BuildShareTextProvider._();

final class BuildShareTextProvider
    extends $FunctionalProvider<BuildShareText, BuildShareText, BuildShareText>
    with $Provider<BuildShareText> {
  BuildShareTextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'buildShareTextProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$buildShareTextHash();

  @$internal
  @override
  $ProviderElement<BuildShareText> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BuildShareText create(Ref ref) {
    return buildShareText(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BuildShareText value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BuildShareText>(value),
    );
  }
}

String _$buildShareTextHash() => r'6879826b7f0ccf6e2d3f8ba17e84e5369f52641b';

@ProviderFor(getClubRanking)
final getClubRankingProvider = GetClubRankingProvider._();

final class GetClubRankingProvider
    extends $FunctionalProvider<GetClubRanking, GetClubRanking, GetClubRanking>
    with $Provider<GetClubRanking> {
  GetClubRankingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getClubRankingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getClubRankingHash();

  @$internal
  @override
  $ProviderElement<GetClubRanking> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetClubRanking create(Ref ref) {
    return getClubRanking(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetClubRanking value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetClubRanking>(value),
    );
  }
}

String _$getClubRankingHash() => r'a4c2923238cb30b00dde8f0226f3f32c3793ee4e';

/// Ranking do clube logado.
///
/// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
/// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
/// regras aparece aqui nem no widget.
///
/// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
/// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
/// derruba a família inteira. O `close_year_page` invalida também o
/// `yearStatusProvider`, que outras telas leem por conta própria.

@ProviderFor(clubRanking)
final clubRankingProvider = ClubRankingFamily._();

/// Ranking do clube logado.
///
/// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
/// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
/// regras aparece aqui nem no widget.
///
/// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
/// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
/// derruba a família inteira. O `close_year_page` invalida também o
/// `yearStatusProvider`, que outras telas leem por conta própria.

final class ClubRankingProvider
    extends $FunctionalProvider<AsyncValue<Ranking>, Ranking, FutureOr<Ranking>>
    with $FutureModifier<Ranking>, $FutureProvider<Ranking> {
  /// Ranking do clube logado.
  ///
  /// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
  /// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
  /// regras aparece aqui nem no widget.
  ///
  /// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
  /// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
  /// derruba a família inteira. O `close_year_page` invalida também o
  /// `yearStatusProvider`, que outras telas leem por conta própria.
  ClubRankingProvider._({
    required ClubRankingFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'clubRankingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubRankingHash();

  @override
  String toString() {
    return r'clubRankingProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Ranking> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Ranking> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return clubRanking(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubRankingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubRankingHash() => r'330dd902fbf33dd9d12cae83a648329e2372f750';

/// Ranking do clube logado.
///
/// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
/// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
/// regras aparece aqui nem no widget.
///
/// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
/// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
/// derruba a família inteira. O `close_year_page` invalida também o
/// `yearStatusProvider`, que outras telas leem por conta própria.

final class ClubRankingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Ranking>, (String, LionsYear)> {
  ClubRankingFamily._()
    : super(
        retry: null,
        name: r'clubRankingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ranking do clube logado.
  ///
  /// Repasse puro para [GetClubRanking]: é lá que as três leituras se juntam, e
  /// em `Ranking.from` que ordem, posição e empate se decidem. Nenhuma dessas
  /// regras aparece aqui nem no widget.
  ///
  /// **Atualiza por invalidação explícita, não por cascata.** Toda tela que
  /// escreve chama `ref.invalidate(clubRankingProvider)` sem argumento, o que
  /// derruba a família inteira. O `close_year_page` invalida também o
  /// `yearStatusProvider`, que outras telas leem por conta própria.

  ClubRankingProvider call(String clubId, LionsYear year) =>
      ClubRankingProvider._(argument: (clubId, year), from: this);

  @override
  String toString() => r'clubRankingProvider';
}

/// Ranking pelo endereço público, sem login.

@ProviderFor(publicRanking)
final publicRankingProvider = PublicRankingFamily._();

/// Ranking pelo endereço público, sem login.

final class PublicRankingProvider
    extends $FunctionalProvider<AsyncValue<Ranking>, Ranking, FutureOr<Ranking>>
    with $FutureModifier<Ranking>, $FutureProvider<Ranking> {
  /// Ranking pelo endereço público, sem login.
  PublicRankingProvider._({
    required PublicRankingFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'publicRankingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicRankingHash();

  @override
  String toString() {
    return r'publicRankingProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Ranking> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Ranking> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return publicRanking(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicRankingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicRankingHash() => r'57a4903a9f16140676af1a16eb01cb246eb1af4b';

/// Ranking pelo endereço público, sem login.

final class PublicRankingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Ranking>, (String, LionsYear)> {
  PublicRankingFamily._()
    : super(
        retry: null,
        name: r'publicRankingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ranking pelo endereço público, sem login.

  PublicRankingProvider call(String slug, LionsYear year) =>
      PublicRankingProvider._(argument: (slug, year), from: this);

  @override
  String toString() => r'publicRankingProvider';
}

/// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
/// Só com sessão.

@ProviderFor(memberStatement)
final memberStatementProvider = MemberStatementFamily._();

/// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
/// Só com sessão.

final class MemberStatementProvider
    extends
        $FunctionalProvider<
          AsyncValue<Statement>,
          Statement,
          FutureOr<Statement>
        >
    with $FutureModifier<Statement>, $FutureProvider<Statement> {
  /// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
  /// Só com sessão.
  MemberStatementProvider._({
    required MemberStatementFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'memberStatementProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$memberStatementHash();

  @override
  String toString() {
    return r'memberStatementProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Statement> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Statement> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return memberStatement(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is MemberStatementProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$memberStatementHash() => r'12b85cc8dabe6dc1c9ec7d32c7531e87172541a5';

/// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
/// Só com sessão.

final class MemberStatementFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Statement>, (String, LionsYear)> {
  MemberStatementFamily._()
    : super(
        retry: null,
        name: r'memberStatementProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Extrato de qualquer associado — inclusive dirigentes e quem saiu do clube.
  /// Só com sessão.

  MemberStatementProvider call(String memberId, LionsYear year) =>
      MemberStatementProvider._(argument: (memberId, year), from: this);

  @override
  String toString() => r'memberStatementProvider';
}

/// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.

@ProviderFor(publicMemberStatement)
final publicMemberStatementProvider = PublicMemberStatementFamily._();

/// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.

final class PublicMemberStatementProvider
    extends
        $FunctionalProvider<
          AsyncValue<Statement>,
          Statement,
          FutureOr<Statement>
        >
    with $FutureModifier<Statement>, $FutureProvider<Statement> {
  /// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.
  PublicMemberStatementProvider._({
    required PublicMemberStatementFamily super.from,
    required (String, LionsYear, String) super.argument,
  }) : super(
         retry: null,
         name: r'publicMemberStatementProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicMemberStatementHash();

  @override
  String toString() {
    return r'publicMemberStatementProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Statement> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Statement> create(Ref ref) {
    final argument = this.argument as (String, LionsYear, String);
    return publicMemberStatement(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicMemberStatementProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicMemberStatementHash() =>
    r'def5c4bdf85b76ece79daf913dd55e959082386d';

/// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.

final class PublicMemberStatementFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<Statement>,
          (String, LionsYear, String)
        > {
  PublicMemberStatementFamily._()
    : super(
        retry: null,
        name: r'publicMemberStatementProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Extrato pelo endereço público — só de quem aparece no ranking daquele ano.

  PublicMemberStatementProvider call(
    String slug,
    LionsYear year,
    String memberId,
  ) => PublicMemberStatementProvider._(
    argument: (slug, year, memberId),
    from: this,
  );

  @override
  String toString() => r'publicMemberStatementProvider';
}

@ProviderFor(clubPointsTable)
final clubPointsTableProvider = ClubPointsTableFamily._();

final class ClubPointsTableProvider
    extends
        $FunctionalProvider<
          AsyncValue<PointsTable>,
          PointsTable,
          FutureOr<PointsTable>
        >
    with $FutureModifier<PointsTable>, $FutureProvider<PointsTable> {
  ClubPointsTableProvider._({
    required ClubPointsTableFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'clubPointsTableProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubPointsTableHash();

  @override
  String toString() {
    return r'clubPointsTableProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PointsTable> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PointsTable> create(Ref ref) {
    final argument = this.argument as String;
    return clubPointsTable(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubPointsTableProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubPointsTableHash() => r'ffe5e3b5bc0402a30e6d55733db438c9a218fbf4';

final class ClubPointsTableFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PointsTable>, String> {
  ClubPointsTableFamily._()
    : super(
        retry: null,
        name: r'clubPointsTableProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ClubPointsTableProvider call(String clubId) =>
      ClubPointsTableProvider._(argument: clubId, from: this);

  @override
  String toString() => r'clubPointsTableProvider';
}

@ProviderFor(publicPointsTable)
final publicPointsTableProvider = PublicPointsTableFamily._();

final class PublicPointsTableProvider
    extends
        $FunctionalProvider<
          AsyncValue<PointsTable>,
          PointsTable,
          FutureOr<PointsTable>
        >
    with $FutureModifier<PointsTable>, $FutureProvider<PointsTable> {
  PublicPointsTableProvider._({
    required PublicPointsTableFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'publicPointsTableProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicPointsTableHash();

  @override
  String toString() {
    return r'publicPointsTableProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PointsTable> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PointsTable> create(Ref ref) {
    final argument = this.argument as String;
    return publicPointsTable(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicPointsTableProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicPointsTableHash() => r'd0169990ee6784c35522ccf8c4410a2d79eba212';

final class PublicPointsTableFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PointsTable>, String> {
  PublicPointsTableFamily._()
    : super(
        retry: null,
        name: r'publicPointsTableProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PublicPointsTableProvider call(String slug) =>
      PublicPointsTableProvider._(argument: slug, from: this);

  @override
  String toString() => r'publicPointsTableProvider';
}
