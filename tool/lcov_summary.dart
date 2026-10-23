// Leitura do `coverage/lcov.info`, num lugar só.
//
// Dois scripts precisam do mesmo número: o `check_coverage.dart`, que barra o
// push abaixo do mínimo, e o `check_readme_numbers.dart`, que confere se o
// README ainda diz a verdade. Duplicar o parser faria os dois divergirem no dia
// em que a lista de exclusões mudasse — e o segundo passaria a acusar
// divergência inventada por ele mesmo.

import 'dart:io';

/// Fora da contagem: código gerado e pontos de entrada que só ligam peças.
const List<String> excluded = [
  '.g.dart',
  '.freezed.dart',
  '/main.dart',
  // Demonstração sem servidor: existe para conferir telas, não é código de
  // produção e nenhum requisito depende dele.
  '/main_demo.dart',
  '/demo/',
  // Variantes de plataforma: só compilam na web, e o teste roda na VM.
  'file_download_web.dart',
  'pwa_install_web.dart',
];

/// Linhas contadas e cobertas de um arquivo.
typedef FileCoverage = ({int total, int covered});

/// O resultado da leitura: os totais e o detalhe por arquivo.
class LcovSummary {
  const LcovSummary({
    required this.totalLines,
    required this.coveredLines,
    required this.byFile,
  });

  final int totalLines;
  final int coveredLines;

  /// Só os arquivos com alguma linha descoberta — é o que orienta o próximo
  /// teste; arquivo inteiro coberto não tem o que mostrar.
  final Map<String, FileCoverage> byFile;

  double get percent => coveredLines / totalLines * 100;
}

/// Lê o relatório. Devolve `null` quando o arquivo não existe ou não tem uma
/// linha sequer contabilizada — quem chama decide se isso é erro ou espera.
LcovSummary? readLcov([String path = 'coverage/lcov.info']) {
  final file = File(path);
  if (!file.existsSync()) return null;

  var totalLines = 0;
  var coveredLines = 0;
  var skipping = false;
  final uncovered = <String, FileCoverage>{};
  String? current;
  var fileTotal = 0;
  var fileCovered = 0;

  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3);
      skipping = excluded.any(current.contains);
      fileTotal = 0;
      fileCovered = 0;
      continue;
    }

    if (skipping) continue;

    if (line.startsWith('DA:')) {
      final parts = line.substring(3).split(',');
      final hits = int.parse(parts[1]);
      fileTotal++;
      if (hits > 0) fileCovered++;
      continue;
    }

    if (line == 'end_of_record' && current != null) {
      totalLines += fileTotal;
      coveredLines += fileCovered;
      if (fileTotal > 0 && fileCovered < fileTotal) {
        uncovered[current] = (total: fileTotal, covered: fileCovered);
      }
      current = null;
    }
  }

  if (totalLines == 0) return null;

  return LcovSummary(
    totalLines: totalLines,
    coveredLines: coveredLines,
    byFile: uncovered,
  );
}
