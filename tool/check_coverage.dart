// Confere a cobertura mínima e barra o CI abaixo dela.
//
//   fvm flutter test --coverage
//   fvm dart run tool/check_coverage.dart
//
// Arquivos gerados (`.g.dart`, `.freezed.dart`) ficam **fora da contagem**:
// incluí-los faria o número medir o gerador, não o projeto.
//
// Atenção ao efeito colateral conhecido de métrica que barra build: ela tende
// a produzir teste de fachada, escrito só para tocar linhas. Se isso aparecer
// em revisão, o remédio é cobrar os casos obrigatórios da lista do handoff —
// não subir a meta.

import 'dart:io';

/// Cobertura mínima, conforme o requisito de qualidade do projeto.
const double _minimum = 80;

/// Fora da contagem: código gerado e pontos de entrada que só ligam peças.
const List<String> _excluded = [
  '.g.dart',
  '.freezed.dart',
  '/main.dart',
  // Demonstração sem Supabase: existe para conferir telas, não é código de
  // produção e nenhum requisito depende dele.
  '/main_demo.dart',
  '/demo/',
  // Variantes de plataforma: só compilam na web, e o teste roda na VM.
  'file_download_web.dart',
  'pwa_install_web.dart',
];

void main() {
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln(
      'coverage/lcov.info não encontrado. '
      'Rode antes: fvm flutter test --coverage',
    );
    exit(1);
  }

  var totalLines = 0;
  var coveredLines = 0;
  var skipping = false;
  final uncovered = <String, ({int total, int covered})>{};
  String? current;
  var fileTotal = 0;
  var fileCovered = 0;

  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3);
      skipping = _excluded.any(current.contains);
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

  if (totalLines == 0) {
    stderr.writeln('Nenhuma linha contabilizada.');
    exit(1);
  }

  final percent = coveredLines / totalLines * 100;

  // Os dez arquivos mais descobertos, para orientar o próximo teste.
  final worst = uncovered.entries.toList()
    ..sort(
      (a, b) => (a.value.covered / a.value.total).compareTo(
        b.value.covered / b.value.total,
      ),
    );

  stdout.writeln(
    'Cobertura: ${percent.toStringAsFixed(1)}% '
    '($coveredLines/$totalLines linhas)',
  );
  stdout.writeln('Mínimo exigido: ${_minimum.toStringAsFixed(0)}%');
  stdout.writeln('');
  stdout.writeln('Menor cobertura:');
  for (final entry in worst.take(10)) {
    final ratio = entry.value.covered / entry.value.total * 100;
    stdout.writeln('  ${ratio.toStringAsFixed(0).padLeft(3)}%  ${entry.key}');
  }

  if (percent < _minimum) {
    stderr.writeln('');
    stderr.writeln('Cobertura abaixo do mínimo.');
    exit(1);
  }
}
