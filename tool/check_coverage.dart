// Confere a cobertura mínima e barra o CI abaixo dela.
//
//   fvm flutter test --coverage
//   fvm dart run tool/check_coverage.dart
//
// Arquivos gerados (`.g.dart`, `.freezed.dart`) ficam **fora da contagem**:
// incluí-los faria o número medir o gerador, não o projeto. A lista completa de
// exclusões, e a leitura do relatório, moram em `lcov_summary.dart`.
//
// Atenção ao efeito colateral conhecido de métrica que barra build: ela tende
// a produzir teste de fachada, escrito só para tocar linhas. Se isso aparecer
// em revisão, o remédio é cobrar os casos obrigatórios da lista do handoff —
// não subir a meta.

import 'dart:io';

import 'lcov_summary.dart';

/// Cobertura mínima, conforme o requisito de qualidade do projeto.
const double _minimum = 80;

void main() {
  final summary = readLcov();

  if (summary == null) {
    stderr.writeln(
      'coverage/lcov.info não encontrado ou sem linhas contabilizadas. '
      'Rode antes: fvm flutter test --coverage',
    );
    exit(1);
  }

  final percent = summary.percent;

  // Os dez arquivos mais descobertos, para orientar o próximo teste.
  final worst = summary.byFile.entries.toList()
    ..sort(
      (a, b) => (a.value.covered / a.value.total).compareTo(
        b.value.covered / b.value.total,
      ),
    );

  stdout.writeln(
    'Cobertura: ${percent.toStringAsFixed(1)}% '
    '(${summary.coveredLines}/${summary.totalLines} linhas)',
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
