// Lê argumentos e variáveis da ferramenta de publicação, sem tocar na rede,
// para recusar configuração errada antes de qualquer pedido.

const String _urlVariable = 'PB_URL';
const String _emailVariable = 'PB_SUPERUSER_EMAIL';
const String _passwordVariable = 'PB_SUPERUSER_PASSWORD';

const String _dryRunFlag = '--dry-run';
const String _applyFlag = '--apply';
const String _allowRemoteFlag = '--allow-remote';
const String _helpFlag = '--help';
const String _helpShortFlag = '-h';

const Set<String> _loopbackHosts = {'127.0.0.1', 'localhost', '::1'};

/// Argumento ou variável inválidos; a mensagem nunca traz valor secreto.
class PublishSnapshotsUsageException implements Exception {
  const PublishSnapshotsUsageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PublishSnapshotsOptions {
  const PublishSnapshotsOptions({
    required this.url,
    required this.email,
    required this.password,
    required this.apply,
    required this.help,
  });

  factory PublishSnapshotsOptions.parse(List<String> args, Map<String, String> environment) {
    var apply = false;
    var dryRun = false;
    var help = false;
    String? allowRemote;
    for (var i = 0; i < args.length; i++) {
      switch (args[i]) {
        case _applyFlag:
          apply = true;
        case _dryRunFlag:
          dryRun = true;
        case _helpFlag || _helpShortFlag:
          help = true;
        case _allowRemoteFlag:
          if (i + 1 >= args.length || args[i + 1].startsWith('-')) {
            throw const PublishSnapshotsUsageException('$_allowRemoteFlag precisa do nome do servidor.');
          }
          allowRemote = args[++i];
        default:
          throw PublishSnapshotsUsageException('Argumento desconhecido: ${args[i]}');
      }
    }
    if (apply && dryRun) {
      throw const PublishSnapshotsUsageException('Use $_applyFlag ou $_dryRunFlag, não os dois.');
    }
    if (help) {
      return PublishSnapshotsOptions(url: Uri(), email: '', password: '', apply: false, help: true);
    }

    String required(String name) {
      final value = environment[name];
      if (value == null || value.isEmpty) {
        throw PublishSnapshotsUsageException('Falta a variável $name.');
      }
      return value;
    }

    final rawUrl = required(_urlVariable);
    final url = Uri.tryParse(rawUrl);
    if (url == null || (url.scheme != 'http' && url.scheme != 'https') || url.host.isEmpty) {
      throw const PublishSnapshotsUsageException(
        '$_urlVariable precisa começar com http:// ou https:// e ter um servidor.',
      );
    }
    final options = PublishSnapshotsOptions(
      url: url,
      email: required(_emailVariable),
      password: required(_passwordVariable),
      apply: apply,
      help: false,
    );
    if (!options.isLocal && allowRemote?.toLowerCase() != url.host.toLowerCase()) {
      throw PublishSnapshotsUsageException('Destino remoto exige $_allowRemoteFlag ${url.host}');
    }
    return options;
  }

  final Uri url;
  final String email;
  final String password;
  final bool apply;
  final bool help;

  bool get isLocal => _loopbackHosts.contains(url.host.toLowerCase());

  static const String usage = '''
Publica de novo os retratos públicos de todos os clubes.

Uso:
  publish_snapshots [--dry-run | --apply] [--allow-remote <servidor>]

Opções:
  --dry-run             só mostra o que seria publicado (padrão)
  --apply               grava os retratos e confere a página pública
  --allow-remote <host> permite um servidor que não é local (o nome tem de ser igual ao do PB_URL)
  --help, -h            mostra este texto

Variáveis obrigatórias:
  PB_URL                  endereço do PocketBase
  PB_SUPERUSER_EMAIL      e-mail do superusuário
  PB_SUPERUSER_PASSWORD   senha do superusuário

Códigos de saída: 0 tudo certo, 1 falha ao publicar ou conferir, 2 uso errado, 3 login recusado.''';
}
