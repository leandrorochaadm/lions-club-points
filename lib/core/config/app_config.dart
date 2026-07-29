/// Configuração de ambiente, informada em tempo de compilação.
///
/// ```bash
/// fvm flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=... \
///   --dart-define=PUBLIC_HOST=lions-pontos.pages.dev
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
  static const String publicHost = String.fromEnvironment(
    'PUBLIC_HOST',
    defaultValue: 'lions-pontos.pages.dev',
  );

  /// `true` quando as duas chaves do Supabase foram informadas.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
