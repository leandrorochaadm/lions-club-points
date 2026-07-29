/// Configuração de ambiente, informada em tempo de compilação.
///
/// ```bash
/// fvm flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=... \
///   --dart-define=PUBLIC_HOST=https://lions-pontos.tektonsoftwares.workers.dev
/// ```
///
/// A chave anônima do Supabase é pública por natureza — quem protege os dados
/// é a RLS no banco, não o segredo da chave.
abstract final class AppConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Host usado para montar o link divulgável do ranking.
  ///
  /// **Vai com `https://`.** O endereço termina numa mensagem de WhatsApp, e
  /// sem o esquema a detecção de link depende do TLD — `.dev` costuma não ser
  /// reconhecido, e o associado recebe um texto que não dá para tocar.
  static const String publicHost = String.fromEnvironment(
    'PUBLIC_HOST',
    defaultValue: 'https://lions-pontos.tektonsoftwares.workers.dev',
  );

  /// `true` quando as duas chaves do Supabase foram informadas.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
