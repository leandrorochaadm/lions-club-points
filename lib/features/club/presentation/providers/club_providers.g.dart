// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'club_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(clubRemoteDataSource)
final clubRemoteDataSourceProvider = ClubRemoteDataSourceProvider._();

final class ClubRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ClubRemoteDataSource,
          ClubRemoteDataSource,
          ClubRemoteDataSource
        >
    with $Provider<ClubRemoteDataSource> {
  ClubRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ClubRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClubRemoteDataSource create(Ref ref) {
    return clubRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClubRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClubRemoteDataSource>(value),
    );
  }
}

String _$clubRemoteDataSourceHash() =>
    r'64b910b5f2743f97a2d4e753acb0e92dccaabe86';

@ProviderFor(clubRepository)
final clubRepositoryProvider = ClubRepositoryProvider._();

final class ClubRepositoryProvider
    extends $FunctionalProvider<ClubRepository, ClubRepository, ClubRepository>
    with $Provider<ClubRepository> {
  ClubRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubRepositoryHash();

  @$internal
  @override
  $ProviderElement<ClubRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ClubRepository create(Ref ref) {
    return clubRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClubRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClubRepository>(value),
    );
  }
}

String _$clubRepositoryHash() => r'41bebdb0f270e564062eaca46b22a874d93d9352';

@ProviderFor(clubAccessRepository)
final clubAccessRepositoryProvider = ClubAccessRepositoryProvider._();

final class ClubAccessRepositoryProvider
    extends
        $FunctionalProvider<
          ClubAccessRepository,
          ClubAccessRepository,
          ClubAccessRepository
        >
    with $Provider<ClubAccessRepository> {
  ClubAccessRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clubAccessRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clubAccessRepositoryHash();

  @$internal
  @override
  $ProviderElement<ClubAccessRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClubAccessRepository create(Ref ref) {
    return clubAccessRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClubAccessRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClubAccessRepository>(value),
    );
  }
}

String _$clubAccessRepositoryHash() =>
    r'79a6aee21c3937020a5a26a79ba4e556985b0d98';

@ProviderFor(slugGenerator)
final slugGeneratorProvider = SlugGeneratorProvider._();

final class SlugGeneratorProvider
    extends $FunctionalProvider<SlugGenerator, SlugGenerator, SlugGenerator>
    with $Provider<SlugGenerator> {
  SlugGeneratorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'slugGeneratorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$slugGeneratorHash();

  @$internal
  @override
  $ProviderElement<SlugGenerator> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SlugGenerator create(Ref ref) {
    return slugGenerator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SlugGenerator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SlugGenerator>(value),
    );
  }
}

String _$slugGeneratorHash() => r'd0018cf769269a40081f7b9cdfcb959864368895';

@ProviderFor(registerClub)
final registerClubProvider = RegisterClubProvider._();

final class RegisterClubProvider
    extends $FunctionalProvider<RegisterClub, RegisterClub, RegisterClub>
    with $Provider<RegisterClub> {
  RegisterClubProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'registerClubProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$registerClubHash();

  @$internal
  @override
  $ProviderElement<RegisterClub> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RegisterClub create(Ref ref) {
    return registerClub(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RegisterClub value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RegisterClub>(value),
    );
  }
}

String _$registerClubHash() => r'6e5c7fd01e86d725635849f70ad52110655a586b';

@ProviderFor(buildAccessMessage)
final buildAccessMessageProvider = BuildAccessMessageProvider._();

final class BuildAccessMessageProvider
    extends
        $FunctionalProvider<
          BuildAccessMessage,
          BuildAccessMessage,
          BuildAccessMessage
        >
    with $Provider<BuildAccessMessage> {
  BuildAccessMessageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'buildAccessMessageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$buildAccessMessageHash();

  @$internal
  @override
  $ProviderElement<BuildAccessMessage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BuildAccessMessage create(Ref ref) {
    return buildAccessMessage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BuildAccessMessage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BuildAccessMessage>(value),
    );
  }
}

String _$buildAccessMessageHash() =>
    r'8065fafeb8860281e3817057efee71eb72c4160c';

@ProviderFor(grantAccess)
final grantAccessProvider = GrantAccessProvider._();

final class GrantAccessProvider
    extends $FunctionalProvider<GrantAccess, GrantAccess, GrantAccess>
    with $Provider<GrantAccess> {
  GrantAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'grantAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$grantAccessHash();

  @$internal
  @override
  $ProviderElement<GrantAccess> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GrantAccess create(Ref ref) {
    return grantAccess(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GrantAccess value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GrantAccess>(value),
    );
  }
}

String _$grantAccessHash() => r'621354e0fc3679b44a0886a3248e37921801a119';

@ProviderFor(closeYear)
final closeYearProvider = CloseYearProvider._();

final class CloseYearProvider
    extends $FunctionalProvider<CloseYear, CloseYear, CloseYear>
    with $Provider<CloseYear> {
  CloseYearProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'closeYearProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$closeYearHash();

  @$internal
  @override
  $ProviderElement<CloseYear> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CloseYear create(Ref ref) {
    return closeYear(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CloseYear value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CloseYear>(value),
    );
  }
}

String _$closeYearHash() => r'5357565fd613ad0683d60952ab1ab90b2a5d6c31';

/// Clube da sessão. Todo o trecho logado depende dele.

@ProviderFor(currentClub)
final currentClubProvider = CurrentClubProvider._();

/// Clube da sessão. Todo o trecho logado depende dele.

final class CurrentClubProvider
    extends $FunctionalProvider<AsyncValue<Club>, Club, FutureOr<Club>>
    with $FutureModifier<Club>, $FutureProvider<Club> {
  /// Clube da sessão. Todo o trecho logado depende dele.
  CurrentClubProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentClubProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentClubHash();

  @$internal
  @override
  $FutureProviderElement<Club> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Club> create(Ref ref) {
    return currentClub(ref);
  }
}

String _$currentClubHash() => r'ea20df1c240d6387dac443033d1a33b4dcdc2c42';

/// Clube pelo endereço público.

@ProviderFor(publicClub)
final publicClubProvider = PublicClubFamily._();

/// Clube pelo endereço público.

final class PublicClubProvider
    extends $FunctionalProvider<AsyncValue<Club>, Club, FutureOr<Club>>
    with $FutureModifier<Club>, $FutureProvider<Club> {
  /// Clube pelo endereço público.
  PublicClubProvider._({
    required PublicClubFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'publicClubProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicClubHash();

  @override
  String toString() {
    return r'publicClubProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Club> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Club> create(Ref ref) {
    final argument = this.argument as String;
    return publicClub(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicClubProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicClubHash() => r'ff3695cc607554d981d6c8a550c35ae33f2f724a';

/// Clube pelo endereço público.

final class PublicClubFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Club>, String> {
  PublicClubFamily._()
    : super(
        retry: null,
        name: r'publicClubProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Clube pelo endereço público.

  PublicClubProvider call(String slug) =>
      PublicClubProvider._(argument: slug, from: this);

  @override
  String toString() => r'publicClubProvider';
}

/// Ano leonístico em andamento.

@ProviderFor(currentLionsYear)
final currentLionsYearProvider = CurrentLionsYearProvider._();

/// Ano leonístico em andamento.

final class CurrentLionsYearProvider
    extends $FunctionalProvider<LionsYear, LionsYear, LionsYear>
    with $Provider<LionsYear> {
  /// Ano leonístico em andamento.
  CurrentLionsYearProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentLionsYearProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentLionsYearHash();

  @$internal
  @override
  $ProviderElement<LionsYear> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LionsYear create(Ref ref) {
    return currentLionsYear(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LionsYear value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LionsYear>(value),
    );
  }
}

String _$currentLionsYearHash() => r'01e24000a5d1c0771093420c415b2da0ad4dfeb7';

/// Anos que o filtro do ranking oferece — só os que têm atividade lançada.

@ProviderFor(clubYears)
final clubYearsProvider = ClubYearsFamily._();

/// Anos que o filtro do ranking oferece — só os que têm atividade lançada.

final class ClubYearsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LionsYear>>,
          List<LionsYear>,
          FutureOr<List<LionsYear>>
        >
    with $FutureModifier<List<LionsYear>>, $FutureProvider<List<LionsYear>> {
  /// Anos que o filtro do ranking oferece — só os que têm atividade lançada.
  ClubYearsProvider._({
    required ClubYearsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'clubYearsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubYearsHash();

  @override
  String toString() {
    return r'clubYearsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<LionsYear>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LionsYear>> create(Ref ref) {
    final argument = this.argument as String;
    return clubYears(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubYearsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubYearsHash() => r'a7afe8ca99b64cf7c1d629c4c6ffe3ebfb862e45';

/// Anos que o filtro do ranking oferece — só os que têm atividade lançada.

final class ClubYearsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<LionsYear>>, String> {
  ClubYearsFamily._()
    : super(
        retry: null,
        name: r'clubYearsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Anos que o filtro do ranking oferece — só os que têm atividade lançada.

  ClubYearsProvider call(String clubId) =>
      ClubYearsProvider._(argument: clubId, from: this);

  @override
  String toString() => r'clubYearsProvider';
}

@ProviderFor(publicClubYears)
final publicClubYearsProvider = PublicClubYearsFamily._();

final class PublicClubYearsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LionsYear>>,
          List<LionsYear>,
          FutureOr<List<LionsYear>>
        >
    with $FutureModifier<List<LionsYear>>, $FutureProvider<List<LionsYear>> {
  PublicClubYearsProvider._({
    required PublicClubYearsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'publicClubYearsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicClubYearsHash();

  @override
  String toString() {
    return r'publicClubYearsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<LionsYear>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LionsYear>> create(Ref ref) {
    final argument = this.argument as String;
    return publicClubYears(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicClubYearsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicClubYearsHash() => r'848014e35b04b35eaebc67730cb675c53464a5f5';

final class PublicClubYearsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<LionsYear>>, String> {
  PublicClubYearsFamily._()
    : super(
        retry: null,
        name: r'publicClubYearsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PublicClubYearsProvider call(String slug) =>
      PublicClubYearsProvider._(argument: slug, from: this);

  @override
  String toString() => r'publicClubYearsProvider';
}

/// Estado do ano: é o que desabilita o envio antes do toque quando o ano
/// está encerrado.

@ProviderFor(yearStatus)
final yearStatusProvider = YearStatusFamily._();

/// Estado do ano: é o que desabilita o envio antes do toque quando o ano
/// está encerrado.

final class YearStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<YearStatus>,
          YearStatus,
          FutureOr<YearStatus>
        >
    with $FutureModifier<YearStatus>, $FutureProvider<YearStatus> {
  /// Estado do ano: é o que desabilita o envio antes do toque quando o ano
  /// está encerrado.
  YearStatusProvider._({
    required YearStatusFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'yearStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$yearStatusHash();

  @override
  String toString() {
    return r'yearStatusProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<YearStatus> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<YearStatus> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return yearStatus(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is YearStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$yearStatusHash() => r'145e6b0767d7909001b8f179808dcd4353d2c83c';

/// Estado do ano: é o que desabilita o envio antes do toque quando o ano
/// está encerrado.

final class YearStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<YearStatus>, (String, LionsYear)> {
  YearStatusFamily._()
    : super(
        retry: null,
        name: r'yearStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Estado do ano: é o que desabilita o envio antes do toque quando o ano
  /// está encerrado.

  YearStatusProvider call(String clubId, LionsYear year) =>
      YearStatusProvider._(argument: (clubId, year), from: this);

  @override
  String toString() => r'yearStatusProvider';
}

@ProviderFor(publicYearStatus)
final publicYearStatusProvider = PublicYearStatusFamily._();

final class PublicYearStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<YearStatus>,
          YearStatus,
          FutureOr<YearStatus>
        >
    with $FutureModifier<YearStatus>, $FutureProvider<YearStatus> {
  PublicYearStatusProvider._({
    required PublicYearStatusFamily super.from,
    required (String, LionsYear) super.argument,
  }) : super(
         retry: null,
         name: r'publicYearStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicYearStatusHash();

  @override
  String toString() {
    return r'publicYearStatusProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<YearStatus> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<YearStatus> create(Ref ref) {
    final argument = this.argument as (String, LionsYear);
    return publicYearStatus(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicYearStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicYearStatusHash() => r'48dece6c6b8bfec51e3d65c3fb5cb754589b7884';

final class PublicYearStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<YearStatus>, (String, LionsYear)> {
  PublicYearStatusFamily._()
    : super(
        retry: null,
        name: r'publicYearStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PublicYearStatusProvider call(String slug, LionsYear year) =>
      PublicYearStatusProvider._(argument: (slug, year), from: this);

  @override
  String toString() => r'publicYearStatusProvider';
}

@ProviderFor(clubAccesses)
final clubAccessesProvider = ClubAccessesFamily._();

final class ClubAccessesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ClubAccess>>,
          List<ClubAccess>,
          FutureOr<List<ClubAccess>>
        >
    with $FutureModifier<List<ClubAccess>>, $FutureProvider<List<ClubAccess>> {
  ClubAccessesProvider._({
    required ClubAccessesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'clubAccessesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$clubAccessesHash();

  @override
  String toString() {
    return r'clubAccessesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ClubAccess>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ClubAccess>> create(Ref ref) {
    final argument = this.argument as String;
    return clubAccesses(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ClubAccessesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$clubAccessesHash() => r'9324b66b0082a3dc0c3ce51ca821167cd0981742';

final class ClubAccessesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ClubAccess>>, String> {
  ClubAccessesFamily._()
    : super(
        retry: null,
        name: r'clubAccessesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ClubAccessesProvider call(String clubId) =>
      ClubAccessesProvider._(argument: clubId, from: this);

  @override
  String toString() => r'clubAccessesProvider';
}
