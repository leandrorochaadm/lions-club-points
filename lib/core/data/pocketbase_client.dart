import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Monta o [PocketBase] com a sessão guardada no navegador.
///
/// O token e o registro do usuário ficam salvos entre recargas da página (no
/// navegador, no `localStorage`). Quem protege os dados são as API Rules do
/// servidor, não o segredo do token.
abstract final class PocketBaseClient {
  static const String authStorageKey = 'pb_auth';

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
}
