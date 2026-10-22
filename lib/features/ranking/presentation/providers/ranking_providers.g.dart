// GENERATED CODE - DO NOT MODIFY BY HAND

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
    r'3172ba935c83c555802b314728d544633e194c2b';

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

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [RankingSourceRepository], senão `null`.
///
/// O teste de tipo é transição: um fake que só conhece o contrato antigo cai no
/// legado, e o passo 27 apaga o teste de tipo.

@ProviderFor(rankingSourceRepository)
final rankingSourceRepositoryProvider = RankingSourceRepositoryProvider._();

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [RankingSourceRepository], senão `null`.
///
/// O teste de tipo é transição: um fake que só conhece o contrato antigo cai no
/// legado, e o passo 27 apaga o teste de tipo.

final class RankingSourceRepositoryProvider
    extends
        $FunctionalProvider<
          RankingSourceRepository?,
          RankingSourceRepository?,
          RankingSourceRepository?
        >
    with $Provider<RankingSourceRepository?> {
  /// O próprio [rankingRepositoryProvider] se ele implementar
  /// [RankingSourceRepository], senão `null`.
  ///
  /// O teste de tipo é transição: um fake que só conhece o contrato antigo cai no
  /// legado, e o passo 27 apaga o teste de tipo.
  RankingSourceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rankingSourceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rankingSourceRepositoryHash();

  @$internal
  @override
  $ProviderElement<RankingSourceRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RankingSourceRepository? create(Ref ref) {
    return rankingSourceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RankingSourceRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RankingSourceRepository?>(value),
    );
  }
}

String _$rankingSourceRepositoryHash() =>
    r'8fd0424e1fcb7d4523d929bc5e50fdb2e77741b3';

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [PublicSnapshotRepository], senão `null`.
///
/// O teste de tipo é transição: o passo 27 junta os contratos.

@ProviderFor(publicSnapshotRepository)
final publicSnapshotRepositoryProvider = PublicSnapshotRepositoryProvider._();

/// O próprio [rankingRepositoryProvider] se ele implementar
/// [PublicSnapshotRepository], senão `null`.
///
/// O teste de tipo é transição: o passo 27 junta os contratos.

final class PublicSnapshotRepositoryProvider
    extends
        $FunctionalProvider<
          PublicSnapshotRepository?,
          PublicSnapshotRepository?,
          PublicSnapshotRepository?
        >
    with $Provider<PublicSnapshotRepository?> {
  /// O próprio [rankingRepositoryProvider] se ele implementar
  /// [PublicSnapshotRepository], senão `null`.
  ///
  /// O teste de tipo é transição: o passo 27 junta os contratos.
  PublicSnapshotRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publicSnapshotRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publicSnapshotRepositoryHash();

  @$internal
  @override
  $ProviderElement<PublicSnapshotRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PublicSnapshotRepository? create(Ref ref) {
    return publicSnapshotRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PublicSnapshotRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PublicSnapshotRepository?>(value),
    );
  }
}

String _$publicSnapshotRepositoryHash() =>
    r'ab74dece135e233aee4c0b87c0b23153eccfa82f';

@ProviderFor(computeScores)
final computeScoresProvider = ComputeScoresProvider._();

final class ComputeScoresProvider
    extends $FunctionalProvider<ComputeScores?, ComputeScores?, ComputeScores?>
    with $Provider<ComputeScores?> {
  ComputeScoresProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'computeScoresProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$computeScoresHash();

  @$internal
  @override
  $ProviderElement<ComputeScores?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ComputeScores? create(Ref ref) {
    return computeScores(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ComputeScores? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ComputeScores?>(value),
    );
  }
}

String _$computeScoresHash() => r'e0a80db0ca456e32691a4b345f9beb2f88b123b3';

@ProviderFor(getPublicSnapshot)
final getPublicSnapshotProvider = GetPublicSnapshotProvider._();

final class GetPublicSnapshotProvider
    extends
        $FunctionalProvider<
          GetPublicSnapshot,
          GetPublicSnapshot,
          GetPublicSnapshot
        >
    with $Provider<GetPublicSnapshot> {
  GetPublicSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getPublicSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getPublicSnapshotHash();

  @$internal
  @override
  $ProviderElement<GetPublicSnapshot> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GetPublicSnapshot create(Ref ref) {
    return getPublicSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetPublicSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetPublicSnapshot>(value),
    );
  }
}

String _$getPublicSnapshotHash() => r'0b06f2407839d30ba7f057c601c830e5a51cedb1';

/// `null` quando não há snapshot ou cálculo (fakes antigos); quem publica
/// (passos 22–23) pula a publicação nesse caso.

@ProviderFor(publishPublicSnapshot)
final publishPublicSnapshotProvider = PublishPublicSnapshotProvider._();

/// `null` quando não há snapshot ou cálculo (fakes antigos); quem publica
/// (passos 22–23) pula a publicação nesse caso.

final class PublishPublicSnapshotProvider
    extends
        $FunctionalProvider<
          PublishPublicSnapshot?,
          PublishPublicSnapshot?,
          PublishPublicSnapshot?
        >
    with $Provider<PublishPublicSnapshot?> {
  /// `null` quando não há snapshot ou cálculo (fakes antigos); quem publica
  /// (passos 22–23) pula a publicação nesse caso.
  PublishPublicSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publishPublicSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publishPublicSnapshotHash();

  @$internal
  @override
  $ProviderElement<PublishPublicSnapshot?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PublishPublicSnapshot? create(Ref ref) {
    return publishPublicSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PublishPublicSnapshot? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PublishPublicSnapshot?>(value),
    );
  }
}

String _$publishPublicSnapshotHash() =>
    r'aa8ff0191dd5a6f349752e36480998714fce96e1';

@ProviderFor(getMemberStatement)
final getMemberStatementProvider = GetMemberStatementProvider._();

final class GetMemberStatementProvider
    extends
        $FunctionalProvider<
          GetMemberStatement,
          GetMemberStatement,
          GetMemberStatement
        >
    with $Provider<GetMemberStatement> {
  GetMemberStatementProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getMemberStatementProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getMemberStatementHash();

  @$internal
  @override
  $ProviderElement<GetMemberStatement> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GetMemberStatement create(Ref ref) {
    return getMemberStatement(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetMemberStatement value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetMemberStatement>(value),
    );
  }
}

String _$getMemberStatementHash() =>
    r'b9ca854ea48b4f977eeaa4f567d0eef62aa88cd9';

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

String _$getClubRankingHash() => r'7642daadf97992e50791e6cf7505ea91c3cd855e';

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

String _$memberStatementHash() => r'97c120f93904e5820303cc6bd01196803e034659';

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
    r'a83df0a0a3a1543eca4ba3f06f07d53e0fd328c6';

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

String _$publicPointsTableHash() => r'29e5de49b5cecf3fa93b72e2656f5cfe8edf6b08';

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
