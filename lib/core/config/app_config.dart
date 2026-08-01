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
  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Versão do `pubspec.yaml`, **com o número do build** — `1.0.0+1`.
  ///
  /// O workflow `Publicar` lê a linha `version:` do próprio `pubspec.yaml` e a
  /// repassa inteira. O Dart não lê o manifesto em tempo de compilação, e
  /// trazer `package_info_plus` só para isto acrescentaria dependência e uma
  /// leitura assíncrona numa tela que hoje não tem nenhuma.
  ///
  /// O valor padrão existe para o build local. Ele acompanha o `pubspec.yaml`
  /// automaticamente: o `tool/hooks/pre-push` incrementa os dois juntos a cada
  /// push, e há teste comparando um com o outro. Mexeu num à mão, mexa no
  /// outro — o push seguinte cobra.
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.2.0+17',
  );

  /// Hash curto do commit publicado. Vazio fora do build de publicação.
  ///
  /// É o que distingue dois deploys da mesma versão: o número do `pubspec` só
  /// muda quando alguém o edita, o commit muda a cada publicação. Sem ele, "o
  /// que está no ar?" não tem resposta olhando a tela.
  /// Não há data no rótulo: com o `+N` crescendo a cada push, ela seria a
  /// terceira forma de dizer a mesma coisa — e a única que envelhece na leitura
  /// ("atualizado nesse dia") sem que nada tenha mudado.
  static const String commitSha = String.fromEnvironment('COMMIT_SHA');
}
