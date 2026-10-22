// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pocketbase_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente do PocketBase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. É criado no
/// `main()` com a sessão salva no navegador e não tem valor padrão: o
/// `main()`, o `main_demo.dart` e os testes o sobrescrevem.

@ProviderFor(pocketBase)
final pocketBaseProvider = PocketBaseProvider._();

/// Cliente do PocketBase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. É criado no
/// `main()` com a sessão salva no navegador e não tem valor padrão: o
/// `main()`, o `main_demo.dart` e os testes o sobrescrevem.

final class PocketBaseProvider
    extends $FunctionalProvider<PocketBase, PocketBase, PocketBase>
    with $Provider<PocketBase> {
  /// Cliente do PocketBase.
  ///
  /// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
  /// apresentação o observa: quem depende dele são os datasources. É criado no
  /// `main()` com a sessão salva no navegador e não tem valor padrão: o
  /// `main()`, o `main_demo.dart` e os testes o sobrescrevem.
  PocketBaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pocketBaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pocketBaseHash();

  @$internal
  @override
  $ProviderElement<PocketBase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PocketBase create(Ref ref) {
    return pocketBase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PocketBase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PocketBase>(value),
    );
  }
}

String _$pocketBaseHash() => r'e6782498333281495dcbd6fa611add92def5cac8';

/// Cliente do Supabase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. Nos testes,
/// nada disto é alcançado — os repositórios são sobrescritos com
/// `ProviderScope(overrides:)`.

@ProviderFor(supabaseClient)
final supabaseClientProvider = SupabaseClientProvider._();

/// Cliente do Supabase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. Nos testes,
/// nada disto é alcançado — os repositórios são sobrescritos com
/// `ProviderScope(overrides:)`.

final class SupabaseClientProvider
    extends $FunctionalProvider<SupabaseClient, SupabaseClient, SupabaseClient>
    with $Provider<SupabaseClient> {
  /// Cliente do Supabase.
  ///
  /// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
  /// apresentação o observa: quem depende dele são os datasources. Nos testes,
  /// nada disto é alcançado — os repositórios são sobrescritos com
  /// `ProviderScope(overrides:)`.
  SupabaseClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supabaseClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supabaseClientHash();

  @$internal
  @override
  $ProviderElement<SupabaseClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SupabaseClient create(Ref ref) {
    return supabaseClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupabaseClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupabaseClient>(value),
    );
  }
}

String _$supabaseClientHash() => r'3db2a4c212c7f24cea9810e376225aa1a6cab012';

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'2f243b04dd88d4803e0fb0a51d03fefcc7e7d876';

/// Entradas e saídas do sistema. O roteador escuta para redirecionar.

@ProviderFor(authChanges)
final authChangesProvider = AuthChangesProvider._();

/// Entradas e saídas do sistema. O roteador escuta para redirecionar.

final class AuthChangesProvider
    extends
        $FunctionalProvider<AsyncValue<AuthState>, AuthState, Stream<AuthState>>
    with $FutureModifier<AuthState>, $StreamProvider<AuthState> {
  /// Entradas e saídas do sistema. O roteador escuta para redirecionar.
  AuthChangesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authChangesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authChangesHash();

  @$internal
  @override
  $StreamProviderElement<AuthState> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<AuthState> create(Ref ref) {
    return authChanges(ref);
  }
}

String _$authChangesHash() => r'bcdc71684d9961d3a384d7c6e3ec96f2f3eba28c';

/// `true` enquanto houver sessão.

@ProviderFor(isSignedIn)
final isSignedInProvider = IsSignedInProvider._();

/// `true` enquanto houver sessão.

final class IsSignedInProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `true` enquanto houver sessão.
  IsSignedInProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isSignedInProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isSignedInHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isSignedIn(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isSignedInHash() => r'a1fe3648c788a2cf8ad8be56b1b743227a8848da';

/// Data e hora de agora.
///
/// Passa por provider para o teste poder fixá-la: o ano leonístico em
/// andamento é derivado daqui, e um teste que dependa do relógio real quebra
/// sozinho em 1º de julho.

@ProviderFor(now)
final nowProvider = NowProvider._();

/// Data e hora de agora.
///
/// Passa por provider para o teste poder fixá-la: o ano leonístico em
/// andamento é derivado daqui, e um teste que dependa do relógio real quebra
/// sozinho em 1º de julho.

final class NowProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Data e hora de agora.
  ///
  /// Passa por provider para o teste poder fixá-la: o ano leonístico em
  /// andamento é derivado daqui, e um teste que dependa do relógio real quebra
  /// sozinho em 1º de julho.
  NowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return now(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$nowHash() => r'cd84bcb298b7b9e78457b899f2d2445afe8d297f';
