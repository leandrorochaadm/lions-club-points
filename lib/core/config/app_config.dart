/// Configuração de ambiente, informada em tempo de compilação.
///
/// ```bash
/// fvm flutter run -d chrome \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=... \
///   --dart-define=POCKETBASE_URL=http://127.0.0.1:8090 \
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

  /// Endereço do servidor PocketBase, com esquema (`http://127.0.0.1:8090`
  /// local, via `tool/pb.sh serve`).
  ///
  /// Sem `defaultValue`: vazio no `flutter test` e no demo, para nenhum teste
  /// abrir rede. Não é segredo — quem protege os dados são as API Rules do
  /// servidor.
  static const String pocketBaseUrl = String.fromEnvironment('POCKETBASE_URL');

  /// Host usado para montar o link divulgável do ranking.
  ///
  /// **Vai com `https://`.** O endereço termina numa mensagem de WhatsApp, e
  /// sem o esquema a detecção de link depende do TLD — `.dev` costuma não ser
  /// reconhecido, e o associado recebe um texto que não dá para tocar.
  static const String publicHost = String.fromEnvironment(
    'PUBLIC_HOST',
    defaultValue: 'https://lions-pontos.tektonsoftwares.workers.dev',
  );

  /// `true` quando as chaves do Supabase e o endereço do PocketBase foram
  /// informados (transição até o passo 27 da migração).
  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty && pocketBaseUrl.isNotEmpty;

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
    defaultValue: '1.2.0+30',
  );

  /// Hash curto do commit publicado. Vazio fora do build de publicação.
  ///
  /// É o que identifica o código publicado: o `+N` ordena duas publicações,
  /// mas não diz qual código foi ao ar. Sem o hash, "o que está no ar?" não tem
  /// resposta olhando a tela.
  ///
  /// Não há data no rótulo: com o `+N` crescendo a cada push, ela seria a
  /// terceira forma de dizer a mesma coisa — e a única que envelhece na leitura
  /// ("atualizado nesse dia") sem que nada tenha mudado.
  static const String commitSha = String.fromEnvironment('COMMIT_SHA');

  /// DSN do projeto no Sentry. Vazio fora do build de publicação — e é isso
  /// que mantém `flutter run`, `tool/run.sh` e `flutter test` sem rede.
  ///
  /// **Não é segredo.** O DSN é público por natureza, como o endereço do
  /// PocketBase: ele permite enviar evento, não ler nenhum.
  static const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

  /// Ambiente publicado — um dos valores de [AppEnvironments].
  ///
  /// O padrão é `development`, que é o que vale em toda máquina de
  /// desenvolvimento: o build de publicação informa o valor certo.
  static const String environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: AppEnvironments.development,
  );

  /// `true` quando há DSN para onde reportar.
  static bool get isSentryEnabled => sentryDsn.isNotEmpty;

  /// Release no formato que o Sentry reconhece — `pacote@versão`.
  ///
  /// **A versão crua não serve.** Mandada sozinha, ela cria um release com nome
  /// que as telas de release e a comparação entre versões do Sentry não
  /// reconhecem. O `commitSha` vai à parte, em `dist`.
  ///
  /// Precisa ser byte a byte o mesmo que o `sentry_dart_plugin` usa ao subir os
  /// source maps: diferindo em um caractere, o upload acontece, o painel não
  /// reclama, e a pilha continua minificada.
  static String get sentryRelease => 'lions_club_points@$appVersion';
}

/// Os três ambientes possíveis em [AppConfig.environment].
///
/// Existem como constantes para o `--dart-define` do CI e a guarda do demo não
/// se desencontrarem por um caractere.
abstract final class AppEnvironments {
  static const String production = 'production';
  static const String demo = 'demo';
  static const String development = 'development';
}
