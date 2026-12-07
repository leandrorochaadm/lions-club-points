// Confere se os números do README ainda descrevem o repositório.
//
//   fvm flutter test --coverage
//   fvm dart run tool/check_readme_numbers.dart [--tests=968] [--strict]
//
// **Por que existe.** O README abre com selos escritos à mão — cobertura e
// quantidade de testes — e repete os mesmos valores na seção "O projeto em
// números", em outra forma. São dois lugares para lembrar de atualizar a cada
// mudança relevante, e ninguém lembra: quando este script foi escrito, o
// "Telas | 14" já estava desatualizado havia tempo, com 16 páginas no disco.
// Número errado num README custa mais que número ausente — ele é lido como
// afirmação, não como estimativa.
//
// **Por que avisa em vez de barrar.** Cobertura e contagem de testes mudam a
// cada teste escrito, e um push travado por causa de um selo seria um estorvo
// — a mesma razão pela qual o `pre-push` não cancela quando não consegue
// consultar o banco. Com `--strict` ele sai com 1, para quem quiser cobrar
// isso em algum passo próprio.
//
// A contagem de testes não sai do disco: `test('...')` dentro de um laço ou de
// um helper contaria errado. Ela vem de quem rodou a suíte, por `--tests=N`;
// sem o argumento, essa linha é a única pulada.

import 'dart:io';

import 'lcov_summary.dart';

/// Uma divergência encontrada: o que o README diz, e o que o repositório diz.
typedef Divergence = ({String what, String inReadme, String actual});

void main(List<String> args) {
  final strict = args.contains('--strict');
  final testsArg = args
      .where((a) => a.startsWith('--tests='))
      .map((a) => int.tryParse(a.substring('--tests='.length)))
      .firstOrNull;

  final readme = File('README.md');
  if (!readme.existsSync()) {
    stderr.writeln('README.md não encontrado.');
    exit(1);
  }
  final text = readme.readAsStringSync();

  final divergences = <Divergence>[];

  /// Compara um valor do README com o real. Um padrão que não casa é
  /// divergência também: significa que o texto mudou de forma e este script
  /// deixou de enxergar o número — falha silenciosa que anularia a conferência.
  void compare(String what, RegExp pattern, String actual) {
    final match = pattern.firstMatch(text);
    if (match == null) {
      divergences.add((
        what: what,
        inReadme: 'padrão não encontrado — o texto mudou de forma?',
        actual: actual,
      ));
      return;
    }
    final found = match.group(1)!;
    if (found != actual) {
      divergences.add((what: what, inReadme: found, actual: actual));
    }
  }

  // ── Cobertura ────────────────────────────────────────────────────────────
  //
  // Relatório velho é pior que relatório ausente: ele faria este script mandar
  // escrever no README um número que já não é verdade — a própria falsidade que
  // ele existe para impedir. Por isso, fonte mais nova que o relatório cancela a
  // conferência de cobertura, em vez de conferir contra dado vencido.
  final coverage = _isCoverageStale() ? null : readLcov();
  if (coverage == null) {
    stdout.writeln(
      'README: sem cobertura fresca — conferência de cobertura pulada. '
      'Rode antes: fvm flutter test --coverage',
    );
  } else {
    final percent = coverage.percent.toStringAsFixed(1);

    compare(
      'selo de cobertura (alt)',
      RegExp(r'alt="Cobertura ([\d.,]+)%"'),
      percent,
    );
    compare(
      'selo de cobertura (src)',
      RegExp(r'badge/cobertura-([\d.]+)%25'),
      percent,
    );
    compare(
      'cobertura em "O projeto em números"',
      RegExp(r'Cobertura de linhas \| \*\*([\d,]+)%\*\*'),
      percent.replaceAll('.', ','),
    );
    compare(
      'linhas cobertas',
      RegExp(r'Cobertura de linhas \| \*\*[\d,]+%\*\* \(([\d.]+) /'),
      _ptBr(coverage.coveredLines),
    );
    compare(
      'linhas contadas',
      RegExp(r'Cobertura de linhas \| \*\*[\d,]+%\*\* \([\d.]+ / ([\d.]+)\)'),
      _ptBr(coverage.totalLines),
    );
  }

  // ── Testes ───────────────────────────────────────────────────────────────
  if (testsArg == null) {
    stdout.writeln(
      'README: sem --tests=N — conferência da quantidade de testes pulada.',
    );
  } else {
    compare(
      'selo de testes (alt)',
      RegExp(r'alt="(\d+) testes"'),
      '$testsArg',
    );
    compare(
      'selo de testes (src)',
      RegExp(r'badge/testes-(\d+)%20passando'),
      '$testsArg',
    );
    compare(
      'testes em "O projeto em números"',
      RegExp(r'Testes automatizados \| \*\*(\d+)\*\*'),
      '$testsArg',
    );
  }

  // ── Contagens de arquivo ─────────────────────────────────────────────────
  compare(
    'arquivos de teste',
    RegExp(r'Testes automatizados \| \*\*\d+\*\*, em (\d+) arquivos'),
    '${_count('test', (p) => p.endsWith('_test.dart'))}',
  );
  compare(
    'arquivos Dart de produção',
    RegExp(r'Código de produção \| (\d+) arquivos Dart'),
    '${_count('lib', _isProductionDart)}',
  );
  compare(
    'telas',
    RegExp(r'\| Telas \| (\d+) \|'),
    '${_count('lib', (p) => p.endsWith('_page.dart'))}',
  );
  compare(
    'migrations',
    RegExp(r'Migrations versionadas \| (\d+) \|'),
    '${_count('supabase/migrations', (p) => p.endsWith('.sql'))}',
  );
  compare(
    'módulos de funcionalidade',
    RegExp(r'\| Módulos de funcionalidade \| (\d+) '),
    '${_countDirs('lib/features')}',
  );
  compare(
    'linhas de produção',
    RegExp(r'\| Linhas de código \| ([\d.]+) de produção'),
    _ptBr(_countLines('lib')),
  );
  compare(
    'linhas de teste',
    RegExp(r'\| Linhas de código \| [\d.]+ de produção e ([\d.]+) de teste'),
    _ptBr(_countLines('test')),
  );
  final schema = _schemaObjects();
  compare('tabelas', RegExp(r'\| Banco de dados \| (\d+) tabelas'), '${schema.tables}');
  compare('funções do banco', RegExp(r'\| Banco de dados \| \d+ tabelas e (\d+) funções'), '${schema.functions}');
  final status = _requirementsStatus();
  compare('requisitos entregues', RegExp(r'\| Requisitos entregues \| (\d+) de'), '${status.done}');
  compare('requisitos no total', RegExp(r'\| Requisitos entregues \| \d+ de (\d+)'), '${status.total}');

  // ── Caminhos ─────────────────────────────────────────────────────────────
  //
  // É o defeito que deu origem a este script: por meses o README apontou para
  // `ranking.png`, `participacao.png` e `extrato.png`, que nunca existiram — três
  // imagens quebradas logo abaixo do texto de venda do projeto. Guardar só os
  // números deixaria de fora justamente o caso que motivou a guarda.
  //
  // Os links para código são o mesmo risco, mais silencioso: um `git mv` em
  // `submit_bar.dart` não toca o README, e o 404 só aparece para quem clicar.
  final broken = _brokenPaths(text);

  if (divergences.isEmpty && broken.isEmpty) {
    stdout.writeln('README: os números e os caminhos conferem.');
    return;
  }

  final saida = strict ? stderr : stdout;

  if (divergences.isNotEmpty) {
    saida.writeln('');
    saida.writeln('README: ${divergences.length} número(s) fora de dia:');
    for (final d in divergences) {
      saida.writeln('  ${d.what}: README diz ${d.inReadme}, é ${d.actual}');
    }
    saida.writeln('');
    saida.writeln('Atualize o README.md — nenhum desses números é automático.');
  }

  if (broken.isNotEmpty) {
    saida.writeln('');
    saida.writeln('README: ${broken.length} problema(s) de caminho:');
    for (final b in broken) {
      saida.writeln('  $b');
    }
  }

  if (strict) exit(1);
}

/// Caminhos que o README cita e o repositório não tem — e o inverso: print na
/// pasta que ninguém referencia.
///
/// Cobre as duas formas em uso: `<img src="...">` e `[texto](caminho)`. Endereço
/// externo e âncora interna ficam de fora — este script confere o disco, não a
/// rede nem a numeração de seções do GitHub.
List<String> _brokenPaths(String text) {
  final problems = <String>[];
  final referenced = <String>{};

  final patterns = [
    RegExp(r'src="([^"]+)"'),
    RegExp(r'\]\(([^)]+)\)'),
  ];

  for (final pattern in patterns) {
    for (final match in pattern.allMatches(text)) {
      final raw = match.group(1)!;
      if (raw.startsWith('http') || raw.startsWith('#') || raw.startsWith('mailto:')) {
        continue;
      }
      // `arquivo.md#secao` aponta para o arquivo; a âncora não é do disco.
      final path = raw.split('#').first;
      if (path.isEmpty) continue;

      referenced.add(path);
      if (FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound) {
        problems.add('caminho citado que não existe: $path');
      }
    }
  }

  // Print que sobrou na pasta é ruído: entrou por engano, ou a seção que o usava
  // saiu do README e ninguém apagou o arquivo.
  final shots = Directory('docs/screenshots');
  if (shots.existsSync()) {
    for (final file in shots.listSync().whereType<File>()) {
      final path = file.path;
      if (!path.endsWith('.png')) continue;
      if (!referenced.contains(path)) {
        problems.add('print que o README não usa: $path');
      }
    }
  }

  return problems;
}

/// O relatório de cobertura ficou para trás do código?
///
/// Verdadeiro também quando ele não existe — quem chama trata os dois casos do
/// mesmo jeito: não há número de cobertura confiável para conferir.
bool _isCoverageStale([String path = 'coverage/lcov.info']) {
  final lcov = File(path);
  if (!lcov.existsSync()) return true;

  final generatedAt = lcov.lastModifiedSync();
  for (final dir in ['lib', 'test']) {
    final directory = Directory(dir);
    if (!directory.existsSync()) continue;
    for (final file in directory.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      if (file.lastModifiedSync().isAfter(generatedAt)) return true;
    }
  }
  return false;
}

/// Quantos arquivos sob [dir] satisfazem [filter].
int _count(String dir, bool Function(String path) filter) {
  final directory = Directory(dir);
  if (!directory.existsSync()) return 0;
  return directory.listSync(recursive: true).whereType<File>().where((f) => filter(f.path)).length;
}

/// How many direct subfolders [dir] has.
int _countDirs(String dir) {
  final directory = Directory(dir);
  if (!directory.existsSync()) return 0;
  return directory.listSync().whereType<Directory>().length;
}

/// Lines of hand-written Dart under [dir], counted like `wc -l`.
int _countLines(String dir) {
  final directory = Directory(dir);
  if (!directory.existsSync()) return 0;
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => _isProductionDart(f.path))
      .map((f) => '\n'.allMatches(f.readAsStringSync()).length)
      .fold(0, (a, b) => a + b);
}

/// Tables and functions the migrations leave in the schema, replayed in file
/// order: a function whose last statement is a `drop` no longer exists.
({int tables, int functions}) _schemaObjects() {
  final directory = Directory('supabase/migrations');
  if (!directory.existsSync()) return (tables: 0, functions: 0);
  final files = directory.listSync().whereType<File>().where((f) => f.path.endsWith('.sql')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  final table = RegExp(
    r'^\s*create\s+table\s+(?:if\s+not\s+exists\s+)?(?:public\.)?(\w+)',
    caseSensitive: false,
    multiLine: true,
  );
  final dropTable = RegExp(
    r'^\s*drop\s+table\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)',
    caseSensitive: false,
    multiLine: true,
  );
  final function = RegExp(
    r'^\s*create\s+(?:or\s+replace\s+)?function\s+(?:public\.)?(\w+)',
    caseSensitive: false,
    multiLine: true,
  );
  final dropFunction = RegExp(
    r'^\s*drop\s+function\s+(?:if\s+exists\s+)?(?:public\.)?(\w+)',
    caseSensitive: false,
    multiLine: true,
  );

  final tables = <String>{};
  final functions = <String>{};
  for (final file in files) {
    final events = <(int, void Function())>[];
    final sql = file.readAsStringSync();
    for (final m in table.allMatches(sql)) {
      events.add((m.start, () => tables.add(m.group(1)!.toLowerCase())));
    }
    for (final m in dropTable.allMatches(sql)) {
      events.add((m.start, () => tables.remove(m.group(1)!.toLowerCase())));
    }
    for (final m in function.allMatches(sql)) {
      events.add((m.start, () => functions.add(m.group(1)!.toLowerCase())));
    }
    for (final m in dropFunction.allMatches(sql)) {
      events.add((m.start, () => functions.remove(m.group(1)!.toLowerCase())));
    }
    events.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, apply) in events) {
      apply();
    }
  }
  return (tables: tables.length, functions: functions.length);
}

/// Done and total requirements, from the summary table of
/// `docs/requirements-status.md` (generated by the plan scripts).
({int done, int total}) _requirementsStatus([String path = 'docs/requirements-status.md']) {
  final file = File(path);
  if (!file.existsSync()) return (done: 0, total: 0);
  final text = file.readAsStringSync();
  final summary = text.split('\n\n').firstWhere((block) => block.contains('| feito |'), orElse: () => '');
  final row = RegExp(r'^\| ([^|]+?) \| (\d+) \|$', multiLine: true);
  var done = 0;
  var total = 0;
  for (final m in row.allMatches(summary)) {
    final count = int.parse(m.group(2)!);
    total += count;
    if (m.group(1) == 'feito') done = count;
  }
  return (done: done, total: total);
}

/// Código de produção: Dart que não foi escrito por gerador.
bool _isProductionDart(String path) =>
    path.endsWith('.dart') && !path.endsWith('.g.dart') && !path.endsWith('.freezed.dart');

/// `4201` → `4.201`, como o README escreve.
String _ptBr(int value) {
  final digits = '$value';
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
