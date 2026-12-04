import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

/// Monta a planilha do ano: o ranking e a lista de participações com seus
/// presentes.
///
/// CSV, para abrir no computador do clube sem biblioteca extra — Excel e
/// Google Planilhas leem os dois. Os números são exatamente os exibidos no
/// sistema, porque saem do mesmo [Ranking].
///
/// A exportação exige sessão: quem abriu o ranking pelo link não tem a opção,
/// e não há caminho direto para o arquivo.
class BuildYearCsv {
  const BuildYearCsv();

  /// Ponto e vírgula, e não vírgula: é o separador que o Excel em português
  /// reconhece sem pedir configuração.
  static const String separator = ';';

  String call({
    required Ranking ranking,
    required List<Activity> activities,
    required Map<String, List<String>> attendeesByActivity,
  }) {
    final buffer = StringBuffer()
      ..writeln('RANKING ${ranking.year.label}')
      ..writeln(_row(['Posição', 'Associado', 'Pontos', 'Participações']));

    for (final entry in ranking.entries) {
      buffer.writeln(
        _row([
          '${entry.position}',
          entry.fullName,
          '${entry.points}',
          '${entry.participations}',
        ]),
      );
    }

    buffer
      ..writeln()
      ..writeln('PARTICIPAÇÕES ${ranking.year.label}')
      // **Observação e causa entram aqui**, e não são enfeite: elas são o que
      // distingue as linhas. Com os antigos lançamentos avulsos nesta mesma lista,
      // cinco linhas "Trazer associado novo" ficam idênticas na planilha — nome do
      // tipo repetido, mesma pontuação —, e é a observação que diz qual é qual. Foi
      // a mesma razão que as trouxe para a lista de participações na tela.
      ..writeln(
        _row([
          'Data',
          'Participação',
          'Tipo',
          'Pontos',
          'Situação',
          'Causa global',
          'Observação',
          'Presentes',
        ]),
      );

    for (final activity in activities) {
      buffer.writeln(
        _row([
          _date(activity.startDate),
          activity.name,
          activity.typeName,
          '${activity.points}',
          // Cancelada em palavra, nunca só em cor: a planilha não tem cor.
          activity.isCanceled ? 'CANCELADA' : 'realizada',
          // Vazio quando não há: a planilha é lida por pessoa, e um '-' ou 'null'
          // numa coluna opcional vira ruído em trinta linhas.
          activity.globalCauseName ?? '',
          activity.note ?? '',
          (attendeesByActivity[activity.id] ?? const []).join(', '),
        ]),
      );
    }

    return buffer.toString();
  }

  String _row(List<String> cells) => cells.map(_escape).join(separator);

  /// Nome com ponto e vírgula ou aspas não pode quebrar a coluna.
  String _escape(String value) {
    final needsQuotes = value.contains(separator) || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
