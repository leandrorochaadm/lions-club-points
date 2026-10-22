import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/data/pocketbase_auth_repository.dart';
import 'package:pocketbase/pocketbase.dart' show PocketBase;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase, SupabaseClient;

part 'pocketbase_providers.g.dart';

/// Cliente do PocketBase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. É criado no
/// `main()` com a sessão salva no navegador e não tem valor padrão: o
/// `main()`, o `main_demo.dart` e os testes o sobrescrevem.
@Riverpod(keepAlive: true)
PocketBase pocketBase(Ref ref) => throw UnimplementedError(
  'pocketBaseProvider deve ser sobrescrito no main(), no main_demo.dart ou no teste.',
);

/// Cliente do Supabase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. Nos testes,
/// nada disto é alcançado — os repositórios são sobrescritos com
/// `ProviderScope(overrides:)`.
@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) => Supabase.instance.client;

// O cliente é resolvido no primeiro uso: montar usecases que só guardam uma
// referência não pode exigir o servidor.
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => PocketBaseAuthRepository(() => ref.read(pocketBaseProvider));

/// Entradas e saídas do sistema. O roteador escuta para redirecionar.
@Riverpod(keepAlive: true)
Stream<void> authChanges(Ref ref) => ref.watch(authRepositoryProvider).changes;

/// `true` enquanto houver sessão.
@riverpod
bool isSignedIn(Ref ref) {
  // Depender do fluxo além do valor atual é o que faz a tela reagir à saída.
  ref.watch(authChangesProvider);
  return ref.watch(authRepositoryProvider).currentSession != null;
}

/// Data e hora de agora.
///
/// Passa por provider para o teste poder fixá-la: o ano leonístico em
/// andamento é derivado daqui, e um teste que dependa do relógio real quebra
/// sozinho em 1º de julho.
@riverpod
DateTime now(Ref ref) => DateTime.now();
