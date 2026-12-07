// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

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
///
/// **É criado uma vez só, e o `refreshListenable` é o que garante isso.**
///
/// Com `ref.watch(isSignedInProvider)` aqui, cada entrada e saída construía um
/// `GoRouter` novo. Trocar o `routerConfig` do `MaterialApp.router` descarta a
/// pilha de navegação inteira e recomeça em [Routes.home] — a tela em uso é
/// desmontada no meio do que estava fazendo.
///
/// O caso real era o cadastro do clube: `RegisterClub` abre a sessão antes de
/// criar o clube, a sessão nova reconstruía o roteador, e o formulário sumia
/// **com a chamada ainda em voo**. O `if (mounted)` engolia o resultado, então
/// nem o erro aparecia — o cadastro falhava em silêncio e a pessoa aterrissava
/// numa sessão sem clube.
///
/// `refreshListenable` faz o que se queria desde o começo: reavalia o
/// [redirectFor] sem recriar coisa alguma.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// Roteador do aplicativo.
///
/// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
/// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
/// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
/// alcançar outro clube.
///
/// **É criado uma vez só, e o `refreshListenable` é o que garante isso.**
///
/// Com `ref.watch(isSignedInProvider)` aqui, cada entrada e saída construía um
/// `GoRouter` novo. Trocar o `routerConfig` do `MaterialApp.router` descarta a
/// pilha de navegação inteira e recomeça em [Routes.home] — a tela em uso é
/// desmontada no meio do que estava fazendo.
///
/// O caso real era o cadastro do clube: `RegisterClub` abre a sessão antes de
/// criar o clube, a sessão nova reconstruía o roteador, e o formulário sumia
/// **com a chamada ainda em voo**. O `if (mounted)` engolia o resultado, então
/// nem o erro aparecia — o cadastro falhava em silêncio e a pessoa aterrissava
/// numa sessão sem clube.
///
/// `refreshListenable` faz o que se queria desde o começo: reavalia o
/// [redirectFor] sem recriar coisa alguma.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Roteador do aplicativo.
  ///
  /// Duas famílias de endereço, e a separação é de segurança, não de estilo: o
  /// trecho público usa **slug**; o trecho logado usa `/clube`, resolvido pelo
  /// vínculo do usuário — assim ninguém troca o slug na barra de endereço para
  /// alcançar outro clube.
  ///
  /// **É criado uma vez só, e o `refreshListenable` é o que garante isso.**
  ///
  /// Com `ref.watch(isSignedInProvider)` aqui, cada entrada e saída construía um
  /// `GoRouter` novo. Trocar o `routerConfig` do `MaterialApp.router` descarta a
  /// pilha de navegação inteira e recomeça em [Routes.home] — a tela em uso é
  /// desmontada no meio do que estava fazendo.
  ///
  /// O caso real era o cadastro do clube: `RegisterClub` abre a sessão antes de
  /// criar o clube, a sessão nova reconstruía o roteador, e o formulário sumia
  /// **com a chamada ainda em voo**. O `if (mounted)` engolia o resultado, então
  /// nem o erro aparecia — o cadastro falhava em silêncio e a pessoa aterrissava
  /// numa sessão sem clube.
  ///
  /// `refreshListenable` faz o que se queria desde o começo: reavalia o
  /// [redirectFor] sem recriar coisa alguma.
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

String _$appRouterHash() => r'30993473887ed2bf13fcd8260d8d7fdbd2afc197';
