// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Roteador do aplicativo.
///
/// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
/// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
/// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
/// alcançar outro clube.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// Roteador do aplicativo.
///
/// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
/// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
/// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
/// alcançar outro clube.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Roteador do aplicativo.
  ///
  /// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
  /// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
  /// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
  /// alcançar outro clube.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'93c4041a6e835efb5f638cd05148d6404b7c6dc5';
