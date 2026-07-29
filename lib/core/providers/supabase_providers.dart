import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'supabase_providers.g.dart';

/// Cliente do Supabase.
///
/// **É a única porta de entrada para o SDK.** Nenhuma tela e nenhum provider de
/// apresentação o observa: quem depende dele são os datasources. Nos testes,
/// nada disto é alcançado — os repositórios são sobrescritos com
/// `ProviderScope(overrides:)`.
@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) => Supabase.instance.client;

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) =>
    AuthRepository(ref.watch(supabaseClientProvider));

/// Entradas e saídas do sistema. O roteador escuta para redirecionar.
@Riverpod(keepAlive: true)
Stream<AuthState> authChanges(Ref ref) =>
    ref.watch(authRepositoryProvider).changes;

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
