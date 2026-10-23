import 'dart:async';

import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Monta o [PocketBase] com a sessão guardada no navegador.
///
/// O token e o registro do usuário ficam salvos entre recargas da página (no
/// navegador, no `localStorage`). Quem protege os dados são as API Rules do
/// servidor, não o segredo do token.
abstract final class PocketBaseClient {
  static const String authStorageKey = 'pb_auth';
  static const Duration refreshTimeout = Duration(seconds: 5);
  static const int _unauthorized = 401;

  /// Lê a sessão salva **antes** de criar o cliente: o `AsyncAuthStore` exige o
  /// valor inicial de forma síncrona. Não renova nem valida o token.
  static Future<PocketBase> create(String baseUrl) async {
    final prefs = await SharedPreferences.getInstance();
    final store = AsyncAuthStore(
      save: (data) => prefs.setString(authStorageKey, data),
      initial: prefs.getString(authStorageKey),
      clear: () => prefs.remove(authStorageKey),
    );
    return PocketBase(baseUrl, authStore: store);
  }

  /// Confere com o servidor a sessão salva no navegador, no início do app.
  ///
  /// Sem isto, um token revogado (senha trocada em outro aparelho, conta
  /// apagada) deixaria a pessoa "logada" numa sessão que o servidor não aceita.
  /// Só a resposta 401 descarta a sessão: erro de rede, 5xx ou demora mantêm a
  /// sessão salva e o app abre; o primeiro pedido decide.
  static Future<void> refreshSession(
    PocketBase pb, {
    Duration timeout = refreshTimeout,
  }) async {
    final store = pb.authStore;
    if (store.token.isEmpty) return;
    final collectionName = store.record?.collectionName ?? '';
    if (!store.isValid || collectionName.isEmpty) {
      store.clear();
      return;
    }
    try {
      await pb.collection(collectionName).authRefresh().timeout(timeout);
    } on ClientException catch (error) {
      if (error.statusCode == _unauthorized) store.clear();
    } on TimeoutException {
      // Mantém a sessão salva: o primeiro pedido decide.
    }
  }
}
