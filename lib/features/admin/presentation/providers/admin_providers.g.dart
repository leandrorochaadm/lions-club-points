// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Injeção da área do administrador.
///
/// Todas as leituras aqui são **repasse puro** — um método, sem decisão e sem
/// composição —, então o provider fala com o repositório direto e o `.unwrap()`
/// é a fronteira inteira. Um usecase que só chamasse `_repository.foo()`
/// acrescentaria arquivo, provider e mock sem habilitar teste que protegesse
/// alguma coisa.

@ProviderFor(adminRemoteDataSource)
final adminRemoteDataSourceProvider = AdminRemoteDataSourceProvider._();

/// Injeção da área do administrador.
///
/// Todas as leituras aqui são **repasse puro** — um método, sem decisão e sem
/// composição —, então o provider fala com o repositório direto e o `.unwrap()`
/// é a fronteira inteira. Um usecase que só chamasse `_repository.foo()`
/// acrescentaria arquivo, provider e mock sem habilitar teste que protegesse
/// alguma coisa.

final class AdminRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          AdminRemoteDataSource,
          AdminRemoteDataSource,
          AdminRemoteDataSource
        >
    with $Provider<AdminRemoteDataSource> {
  /// Injeção da área do administrador.
  ///
  /// Todas as leituras aqui são **repasse puro** — um método, sem decisão e sem
  /// composição —, então o provider fala com o repositório direto e o `.unwrap()`
  /// é a fronteira inteira. Um usecase que só chamasse `_repository.foo()`
  /// acrescentaria arquivo, provider e mock sem habilitar teste que protegesse
  /// alguma coisa.
  AdminRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<AdminRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AdminRemoteDataSource create(Ref ref) {
    return adminRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRemoteDataSource>(value),
    );
  }
}

String _$adminRemoteDataSourceHash() =>
    r'dafdc636d1731095ef65227e7bfa675f3b7f488e';

@ProviderFor(legacyAdminRemoteDataSource)
final legacyAdminRemoteDataSourceProvider =
    LegacyAdminRemoteDataSourceProvider._();

final class LegacyAdminRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          LegacyAdminRemoteDataSource,
          LegacyAdminRemoteDataSource,
          LegacyAdminRemoteDataSource
        >
    with $Provider<LegacyAdminRemoteDataSource> {
  LegacyAdminRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'legacyAdminRemoteDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$legacyAdminRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<LegacyAdminRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LegacyAdminRemoteDataSource create(Ref ref) {
    return legacyAdminRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LegacyAdminRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LegacyAdminRemoteDataSource>(value),
    );
  }
}

String _$legacyAdminRemoteDataSourceHash() =>
    r'6078af34c2d988aa104e4e63074448a516d218df';

@ProviderFor(adminRepository)
final adminRepositoryProvider = AdminRepositoryProvider._();

final class AdminRepositoryProvider
    extends
        $FunctionalProvider<AdminRepository, AdminRepository, AdminRepository>
    with $Provider<AdminRepository> {
  AdminRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdminRepository create(Ref ref) {
    return adminRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRepository>(value),
    );
  }
}

String _$adminRepositoryHash() => r'b282df53cec20916f9fb0bc487c92cf7049cacf8';

/// O contrato novo de ações do admin, ou `null` se o repositório sobrescrito
/// não o conhece (o `AdminActions` cai no caminho legado). Sai no passo 27.

@ProviderFor(adminManagementRepository)
final adminManagementRepositoryProvider = AdminManagementRepositoryProvider._();

/// O contrato novo de ações do admin, ou `null` se o repositório sobrescrito
/// não o conhece (o `AdminActions` cai no caminho legado). Sai no passo 27.

final class AdminManagementRepositoryProvider
    extends
        $FunctionalProvider<
          AdminManagementRepository?,
          AdminManagementRepository?,
          AdminManagementRepository?
        >
    with $Provider<AdminManagementRepository?> {
  /// O contrato novo de ações do admin, ou `null` se o repositório sobrescrito
  /// não o conhece (o `AdminActions` cai no caminho legado). Sai no passo 27.
  AdminManagementRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminManagementRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminManagementRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminManagementRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AdminManagementRepository? create(Ref ref) {
    return adminManagementRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminManagementRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminManagementRepository?>(value),
    );
  }
}

String _$adminManagementRepositoryHash() =>
    r'660eaeb3b35ed605287fcd202a2ad75d8d8df8ff';

/// As ações passam pelo caso de uso, que decide cargo, prazo e alvo; o servidor
/// só autoriza. O código do convite é a chave da leitura anônima dele, por isso
/// `Random.secure()`.

@ProviderFor(adminActions)
final adminActionsProvider = AdminActionsProvider._();

/// As ações passam pelo caso de uso, que decide cargo, prazo e alvo; o servidor
/// só autoriza. O código do convite é a chave da leitura anônima dele, por isso
/// `Random.secure()`.

final class AdminActionsProvider
    extends $FunctionalProvider<AdminActions, AdminActions, AdminActions>
    with $Provider<AdminActions> {
  /// As ações passam pelo caso de uso, que decide cargo, prazo e alvo; o servidor
  /// só autoriza. O código do convite é a chave da leitura anônima dele, por isso
  /// `Random.secure()`.
  AdminActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminActionsHash();

  @$internal
  @override
  $ProviderElement<AdminActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdminActions create(Ref ref) {
    return adminActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminActions>(value),
    );
  }
}

String _$adminActionsHash() => r'46d72a04741640bab4e052252908aee2df8f3e08';

@ProviderFor(buildFounderInviteMessage)
final buildFounderInviteMessageProvider = BuildFounderInviteMessageProvider._();

final class BuildFounderInviteMessageProvider
    extends
        $FunctionalProvider<
          BuildFounderInviteMessage,
          BuildFounderInviteMessage,
          BuildFounderInviteMessage
        >
    with $Provider<BuildFounderInviteMessage> {
  BuildFounderInviteMessageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'buildFounderInviteMessageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$buildFounderInviteMessageHash();

  @$internal
  @override
  $ProviderElement<BuildFounderInviteMessage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BuildFounderInviteMessage create(Ref ref) {
    return buildFounderInviteMessage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BuildFounderInviteMessage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BuildFounderInviteMessage>(value),
    );
  }
}

String _$buildFounderInviteMessageHash() =>
    r'b168edeb33f9f441f0ea5e0ba864afe671526240';

/// Os clubes da plataforma.

@ProviderFor(adminClubs)
final adminClubsProvider = AdminClubsProvider._();

/// Os clubes da plataforma.

final class AdminClubsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AdminClub>>,
          List<AdminClub>,
          FutureOr<List<AdminClub>>
        >
    with $FutureModifier<List<AdminClub>>, $FutureProvider<List<AdminClub>> {
  /// Os clubes da plataforma.
  AdminClubsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminClubsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminClubsHash();

  @$internal
  @override
  $FutureProviderElement<List<AdminClub>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AdminClub>> create(Ref ref) {
    return adminClubs(ref);
  }
}

String _$adminClubsHash() => r'bc0212118b0f4f6eb85814f38c0a351edf706e8e';

@ProviderFor(listFounderInvites)
final listFounderInvitesProvider = ListFounderInvitesProvider._();

final class ListFounderInvitesProvider
    extends
        $FunctionalProvider<
          ListFounderInvites,
          ListFounderInvites,
          ListFounderInvites
        >
    with $Provider<ListFounderInvites> {
  ListFounderInvitesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'listFounderInvitesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listFounderInvitesHash();

  @$internal
  @override
  $ProviderElement<ListFounderInvites> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ListFounderInvites create(Ref ref) {
    return listFounderInvites(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListFounderInvites value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListFounderInvites>(value),
    );
  }
}

String _$listFounderInvitesHash() =>
    r'49942b53efd1d862f246b43bc8d202658ad7e559';

/// Os convites de fundação, pendentes primeiro — a ordem vem do
/// `ListFounderInvites`, e a tela não reordena nada.

@ProviderFor(adminInvites)
final adminInvitesProvider = AdminInvitesProvider._();

/// Os convites de fundação, pendentes primeiro — a ordem vem do
/// `ListFounderInvites`, e a tela não reordena nada.

final class AdminInvitesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AdminInvite>>,
          List<AdminInvite>,
          FutureOr<List<AdminInvite>>
        >
    with
        $FutureModifier<List<AdminInvite>>,
        $FutureProvider<List<AdminInvite>> {
  /// Os convites de fundação, pendentes primeiro — a ordem vem do
  /// `ListFounderInvites`, e a tela não reordena nada.
  AdminInvitesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminInvitesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminInvitesHash();

  @$internal
  @override
  $FutureProviderElement<List<AdminInvite>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<AdminInvite>> create(Ref ref) {
    return adminInvites(ref);
  }
}

String _$adminInvitesHash() => r'1c8a300259c5e4945a51facd7b6e61fe880c0c91';

/// Tudo o que a tela de detalhe de um clube mostra.

@ProviderFor(adminClubDetail)
final adminClubDetailProvider = AdminClubDetailFamily._();

/// Tudo o que a tela de detalhe de um clube mostra.

final class AdminClubDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<AdminClubDetail>,
          AdminClubDetail,
          FutureOr<AdminClubDetail>
        >
    with $FutureModifier<AdminClubDetail>, $FutureProvider<AdminClubDetail> {
  /// Tudo o que a tela de detalhe de um clube mostra.
  AdminClubDetailProvider._({
    required AdminClubDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'adminClubDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$adminClubDetailHash();

  @override
  String toString() {
    return r'adminClubDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AdminClubDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AdminClubDetail> create(Ref ref) {
    final argument = this.argument as String;
    return adminClubDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminClubDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$adminClubDetailHash() => r'1342e5db0e0056caff51990abb97c569bd5e9566';

/// Tudo o que a tela de detalhe de um clube mostra.

final class AdminClubDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<AdminClubDetail>, String> {
  AdminClubDetailFamily._()
    : super(
        retry: null,
        name: r'adminClubDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Tudo o que a tela de detalhe de um clube mostra.

  AdminClubDetailProvider call(String clubId) =>
      AdminClubDetailProvider._(argument: clubId, from: this);

  @override
  String toString() => r'adminClubDetailProvider';
}
