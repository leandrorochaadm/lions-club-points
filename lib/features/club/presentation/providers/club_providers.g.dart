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
    r'6eb791134887dc22fc33087dfe6686f391840bc4';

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

/// O contrato novo de convite, ou `null` se o repositório ainda for o legado
/// (os usecases caem no caminho antigo). Sai no passo 27.

@ProviderFor(inviteRepository)
final inviteRepositoryProvider = InviteRepositoryProvider._();

/// O contrato novo de convite, ou `null` se o repositório ainda for o legado
/// (os usecases caem no caminho antigo). Sai no passo 27.

final class InviteRepositoryProvider
    extends
        $FunctionalProvider<
          InviteRepository?,
          InviteRepository?,
          InviteRepository?
        >
    with $Provider<InviteRepository?> {
  /// O contrato novo de convite, ou `null` se o repositório ainda for o legado
  /// (os usecases caem no caminho antigo). Sai no passo 27.
  InviteRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inviteRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inviteRepositoryHash();

  @$internal
  @override
  $ProviderElement<InviteRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InviteRepository? create(Ref ref) {
    return inviteRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InviteRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InviteRepository?>(value),
    );
  }
}

String _$inviteRepositoryHash() => r'b1590a9ee125be9c34a31f70f6fbca7dbff4b063';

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

/// O contrato novo de gestão de acesso, ou `null` se o repositório sobrescrito
/// não o conhece (o `ManageAccess` cai no caminho legado). Sai no passo 27.

@ProviderFor(accessManagementRepository)
final accessManagementRepositoryProvider =
    AccessManagementRepositoryProvider._();

/// O contrato novo de gestão de acesso, ou `null` se o repositório sobrescrito
/// não o conhece (o `ManageAccess` cai no caminho legado). Sai no passo 27.

final class AccessManagementRepositoryProvider
    extends
        $FunctionalProvider<
          AccessManagementRepository?,
          AccessManagementRepository?,
          AccessManagementRepository?
        >
    with $Provider<AccessManagementRepository?> {
  /// O contrato novo de gestão de acesso, ou `null` se o repositório sobrescrito
  /// não o conhece (o `ManageAccess` cai no caminho legado). Sai no passo 27.
  AccessManagementRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accessManagementRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accessManagementRepositoryHash();

  @$internal
  @override
  $ProviderElement<AccessManagementRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AccessManagementRepository? create(Ref ref) {
    return accessManagementRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccessManagementRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccessManagementRepository?>(value),
    );
  }
}

String _$accessManagementRepositoryHash() =>
    r'9708d8cacb694a773b417155eba58f35a349a9ea';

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

/// Não recebe mais nada de autenticação para criar conta: quem cadastra o clube
/// já entrou pelo convite, e não há conta a criar nem a desfazer. O id da
/// sessão só identifica o fundador.

@ProviderFor(registerClub)
final registerClubProvider = RegisterClubProvider._();

/// Não recebe mais nada de autenticação para criar conta: quem cadastra o clube
/// já entrou pelo convite, e não há conta a criar nem a desfazer. O id da
/// sessão só identifica o fundador.

final class RegisterClubProvider
    extends $FunctionalProvider<RegisterClub, RegisterClub, RegisterClub>
    with $Provider<RegisterClub> {
  /// Não recebe mais nada de autenticação para criar conta: quem cadastra o clube
  /// já entrou pelo convite, e não há conta a criar nem a desfazer. O id da
  /// sessão só identifica o fundador.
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

String _$registerClubHash() => r'41efa8a10768d720f8d86a7436690928a5ec8e1f';

/// Passa pelo caso de uso, que decide cargo, prazo e alvo; o servidor só
/// autoriza.

@ProviderFor(manageAccess)
final manageAccessProvider = ManageAccessProvider._();

/// Passa pelo caso de uso, que decide cargo, prazo e alvo; o servidor só
/// autoriza.

final class ManageAccessProvider
    extends $FunctionalProvider<ManageAccess, ManageAccess, ManageAccess>
    with $Provider<ManageAccess> {
  /// Passa pelo caso de uso, que decide cargo, prazo e alvo; o servidor só
  /// autoriza.
  ManageAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'manageAccessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$manageAccessHash();

  @$internal
  @override
  $ProviderElement<ManageAccess> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ManageAccess create(Ref ref) {
    return manageAccess(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ManageAccess value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ManageAccess>(value),
    );
  }
}

String _$manageAccessHash() => r'6515d309071bd59c23779b1a03480a99719cb3c6';

@ProviderFor(acceptInvite)
final acceptInviteProvider = AcceptInviteProvider._();

final class AcceptInviteProvider
    extends $FunctionalProvider<AcceptInvite, AcceptInvite, AcceptInvite>
    with $Provider<AcceptInvite> {
  AcceptInviteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'acceptInviteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$acceptInviteHash();

  @$internal
  @override
  $ProviderElement<AcceptInvite> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AcceptInvite create(Ref ref) {
    return acceptInvite(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AcceptInvite value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AcceptInvite>(value),
    );
  }
}

String _$acceptInviteHash() => r'9cc124cc114799a55d9ff74ee9f00d81c008240b';

@ProviderFor(getInvitePreview)
final getInvitePreviewProvider = GetInvitePreviewProvider._();

final class GetInvitePreviewProvider
    extends
        $FunctionalProvider<
          GetInvitePreview,
          GetInvitePreview,
          GetInvitePreview
        >
    with $Provider<GetInvitePreview> {
  GetInvitePreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getInvitePreviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getInvitePreviewHash();

  @$internal
  @override
  $ProviderElement<GetInvitePreview> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetInvitePreview create(Ref ref) {
    return getInvitePreview(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetInvitePreview value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetInvitePreview>(value),
    );
  }
}

String _$getInvitePreviewHash() => r'c7de1f9806e41fc721e0a2e992dc542c1f54ae62';

@ProviderFor(getFounderInvite)
final getFounderInviteProvider = GetFounderInviteProvider._();

final class GetFounderInviteProvider
    extends
        $FunctionalProvider<
          GetFounderInvite,
          GetFounderInvite,
          GetFounderInvite
        >
    with $Provider<GetFounderInvite> {
  GetFounderInviteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getFounderInviteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getFounderInviteHash();

  @$internal
  @override
  $ProviderElement<GetFounderInvite> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetFounderInvite create(Ref ref) {
    return getFounderInvite(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetFounderInvite value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetFounderInvite>(value),
    );
  }
}

String _$getFounderInviteHash() => r'1a4cabae111694d2a523b6f56057cee165fa98df';

@ProviderFor(buildInviteMessage)
final buildInviteMessageProvider = BuildInviteMessageProvider._();

final class BuildInviteMessageProvider
    extends
        $FunctionalProvider<
          BuildInviteMessage,
          BuildInviteMessage,
          BuildInviteMessage
        >
    with $Provider<BuildInviteMessage> {
  BuildInviteMessageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'buildInviteMessageProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$buildInviteMessageHash();

  @$internal
  @override
  $ProviderElement<BuildInviteMessage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BuildInviteMessage create(Ref ref) {
    return buildInviteMessage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BuildInviteMessage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BuildInviteMessage>(value),
    );
  }
}

String _$buildInviteMessageHash() =>
    r'7dc13e6f48b9cfdbe2248c82c91a10d4284a982c';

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

String _$closeYearHash() => r'feb4ecae666ef32455d875c4b64ebc60c68afcde';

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

/// Anos que o filtro do ranking oferece — só os que têm participação lançada.

@ProviderFor(clubYears)
final clubYearsProvider = ClubYearsFamily._();

/// Anos que o filtro do ranking oferece — só os que têm participação lançada.

final class ClubYearsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LionsYear>>,
          List<LionsYear>,
          FutureOr<List<LionsYear>>
        >
    with $FutureModifier<List<LionsYear>>, $FutureProvider<List<LionsYear>> {
  /// Anos que o filtro do ranking oferece — só os que têm participação lançada.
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

/// Anos que o filtro do ranking oferece — só os que têm participação lançada.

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

  /// Anos que o filtro do ranking oferece — só os que têm participação lançada.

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

/// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
/// clube.
///
/// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
/// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
/// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
///
/// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
/// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
/// ele sem quebrar.

@ProviderFor(myClubAccess)
final myClubAccessProvider = MyClubAccessFamily._();

/// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
/// clube.
///
/// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
/// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
/// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
///
/// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
/// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
/// ele sem quebrar.

final class MyClubAccessProvider
    extends
        $FunctionalProvider<
          AsyncValue<ClubAccess?>,
          ClubAccess?,
          FutureOr<ClubAccess?>
        >
    with $FutureModifier<ClubAccess?>, $FutureProvider<ClubAccess?> {
  /// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
  /// clube.
  ///
  /// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
  /// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
  /// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
  ///
  /// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
  /// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
  /// ele sem quebrar.
  MyClubAccessProvider._({
    required MyClubAccessFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'myClubAccessProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$myClubAccessHash();

  @override
  String toString() {
    return r'myClubAccessProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ClubAccess?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ClubAccess?> create(Ref ref) {
    final argument = this.argument as String;
    return myClubAccess(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MyClubAccessProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$myClubAccessHash() => r'bd432ab53dd3935343d14d44cee8843cc91d9add';

/// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
/// clube.
///
/// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
/// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
/// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
///
/// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
/// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
/// ele sem quebrar.

final class MyClubAccessFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ClubAccess?>, String> {
  MyClubAccessFamily._()
    : super(
        retry: null,
        name: r'myClubAccessProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
  /// clube.
  ///
  /// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
  /// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
  /// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
  ///
  /// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
  /// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
  /// ele sem quebrar.

  MyClubAccessProvider call(String clubId) =>
      MyClubAccessProvider._(argument: clubId, from: this);

  @override
  String toString() => r'myClubAccessProvider';
}

/// Prévia do convite, por código.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
/// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
/// o que fazer com cada estado é a tela, lendo a entidade.
///
/// Família por código porque a tela recebe o código pelo endereço, e duas abas
/// abertas em convites diferentes não podem compartilhar resposta.

@ProviderFor(invitePreview)
final invitePreviewProvider = InvitePreviewFamily._();

/// Prévia do convite, por código.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
/// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
/// o que fazer com cada estado é a tela, lendo a entidade.
///
/// Família por código porque a tela recebe o código pelo endereço, e duas abas
/// abertas em convites diferentes não podem compartilhar resposta.

final class InvitePreviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<InvitePreview>,
          InvitePreview,
          FutureOr<InvitePreview>
        >
    with $FutureModifier<InvitePreview>, $FutureProvider<InvitePreview> {
  /// Prévia do convite, por código.
  ///
  /// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
  /// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
  /// o que fazer com cada estado é a tela, lendo a entidade.
  ///
  /// Família por código porque a tela recebe o código pelo endereço, e duas abas
  /// abertas em convites diferentes não podem compartilhar resposta.
  InvitePreviewProvider._({
    required InvitePreviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'invitePreviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$invitePreviewHash();

  @override
  String toString() {
    return r'invitePreviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<InvitePreview> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InvitePreview> create(Ref ref) {
    final argument = this.argument as String;
    return invitePreview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is InvitePreviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$invitePreviewHash() => r'1d8cf11f0f659553c359ce81dbe196e856ffc9eb';

/// Prévia do convite, por código.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
/// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
/// o que fazer com cada estado é a tela, lendo a entidade.
///
/// Família por código porque a tela recebe o código pelo endereço, e duas abas
/// abertas em convites diferentes não podem compartilhar resposta.

final class InvitePreviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<InvitePreview>, String> {
  InvitePreviewFamily._()
    : super(
        retry: null,
        name: r'invitePreviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Prévia do convite, por código.
  ///
  /// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
  /// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
  /// o que fazer com cada estado é a tela, lendo a entidade.
  ///
  /// Família por código porque a tela recebe o código pelo endereço, e duas abas
  /// abertas em convites diferentes não podem compartilhar resposta.

  InvitePreviewProvider call(String code) =>
      InvitePreviewProvider._(argument: code, from: this);

  @override
  String toString() => r'invitePreviewProvider';
}

/// Se a conta em sessão pode cadastrar clube.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o `.unwrap()` é
/// a fronteira inteira. A decisão está na entidade (`canRegisterClub`), e é ela
/// que as duas telas consultam.
///
/// **Não invalide este provider enquanto o formulário de cadastro estiver
/// aberto.** O `AsyncView` que o consome semeia a tela; um `invalidate` externo
/// derrubaria a subárvore levando junto o que a pessoa digitou. O único
/// `invalidate` permitido é o `onRetry`, que só existe no ramo de erro — onde
/// formulário nenhum chegou a ser montado.

@ProviderFor(founderInvite)
final founderInviteProvider = FounderInviteProvider._();

/// Se a conta em sessão pode cadastrar clube.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o `.unwrap()` é
/// a fronteira inteira. A decisão está na entidade (`canRegisterClub`), e é ela
/// que as duas telas consultam.
///
/// **Não invalide este provider enquanto o formulário de cadastro estiver
/// aberto.** O `AsyncView` que o consome semeia a tela; um `invalidate` externo
/// derrubaria a subárvore levando junto o que a pessoa digitou. O único
/// `invalidate` permitido é o `onRetry`, que só existe no ramo de erro — onde
/// formulário nenhum chegou a ser montado.

final class FounderInviteProvider
    extends
        $FunctionalProvider<
          AsyncValue<FounderInvite>,
          FounderInvite,
          FutureOr<FounderInvite>
        >
    with $FutureModifier<FounderInvite>, $FutureProvider<FounderInvite> {
  /// Se a conta em sessão pode cadastrar clube.
  ///
  /// **Repasse puro**: um método, sem decisão e sem composição — o `.unwrap()` é
  /// a fronteira inteira. A decisão está na entidade (`canRegisterClub`), e é ela
  /// que as duas telas consultam.
  ///
  /// **Não invalide este provider enquanto o formulário de cadastro estiver
  /// aberto.** O `AsyncView` que o consome semeia a tela; um `invalidate` externo
  /// derrubaria a subárvore levando junto o que a pessoa digitou. O único
  /// `invalidate` permitido é o `onRetry`, que só existe no ramo de erro — onde
  /// formulário nenhum chegou a ser montado.
  FounderInviteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'founderInviteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$founderInviteHash();

  @$internal
  @override
  $FutureProviderElement<FounderInvite> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FounderInvite> create(Ref ref) {
    return founderInvite(ref);
  }
}

String _$founderInviteHash() => r'd67279bc41b0fec7c2b72977f9b2c34700be5aab';

/// Convite pendente do outro dirigente. Repasse puro, como o anterior.
///
/// Sem nova tentativa automática: o cartão já oferece "tentar de novo", e a
/// tentativa em segundo plano deixaria um temporizador vivo nas telas que não
/// dependem do convite.

@ProviderFor(partnerInvite)
final partnerInviteProvider = PartnerInviteProvider._();

/// Convite pendente do outro dirigente. Repasse puro, como o anterior.
///
/// Sem nova tentativa automática: o cartão já oferece "tentar de novo", e a
/// tentativa em segundo plano deixaria um temporizador vivo nas telas que não
/// dependem do convite.

final class PartnerInviteProvider
    extends
        $FunctionalProvider<
          AsyncValue<PartnerInvite?>,
          PartnerInvite?,
          FutureOr<PartnerInvite?>
        >
    with $FutureModifier<PartnerInvite?>, $FutureProvider<PartnerInvite?> {
  /// Convite pendente do outro dirigente. Repasse puro, como o anterior.
  ///
  /// Sem nova tentativa automática: o cartão já oferece "tentar de novo", e a
  /// tentativa em segundo plano deixaria um temporizador vivo nas telas que não
  /// dependem do convite.
  PartnerInviteProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'partnerInviteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$partnerInviteHash();

  @$internal
  @override
  $FutureProviderElement<PartnerInvite?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PartnerInvite?> create(Ref ref) {
    return partnerInvite(ref);
  }
}

String _$partnerInviteHash() => r'6f50701e6c1e7910dac4f1bd446b6f74e355d3b2';
