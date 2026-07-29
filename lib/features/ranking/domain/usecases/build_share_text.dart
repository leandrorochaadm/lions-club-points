import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

/// Monta a mensagem do ranking pronta para colar no grupo do WhatsApp.
///
/// O formato é conteúdo de negócio, não de tela — o clube leria a mesma
/// mensagem impressa. Por isso mora no domínio, com teste próprio, e não
/// dentro do botão de copiar.
///
/// Regras do requisito:
/// - **só os dez primeiros**: a tela mostra todos, a mensagem não;
/// - o rodapé traz o link e avisa, em linguagem para leigos, que qualquer um
///   pode abrir e que **o link nunca muda**;
/// - clube com dez associados ou menos recebe a lista completa, e a frase se
///   ajusta.
class BuildShareText {
  const BuildShareText();

  /// Quantos colocados a mensagem traz.
  static const int limit = 10;

  String call({
    required Ranking ranking,
    required String clubName,
    required String link,
    required DateTime updatedAt,
  }) {
    final complete = ranking.entries.length <= limit;
    final shown = complete ? ranking.entries : ranking.top(limit);

    final lines = <String>[
      // O troféu está no modelo aprovado da mensagem. A regra "nada de emoji"
      // vale para a interface, onde existe `Icons.*` e o desenho precisa
      // acompanhar o tema; no WhatsApp não há ícone de tema a seguir.
      '🏆 Ranking ${ranking.year.label} — $clubName',
      'Atualizado em ${_dayMonth(updatedAt)}',
      '',
      for (final entry in shown)
        '${entry.position}º  ${entry.fullName} — ${entry.points} pontos '
            '(${entry.participations} '
            '${entry.participations == 1 ? 'participação' : 'participações'})',
      '',
      complete
          ? 'Veja o ranking atualizado quando quiser:'
          : 'Veja a lista completa e o ranking atualizado quando quiser:',
      link,
      '',
      'Este link é sempre o mesmo. Salve no celular.',
    ];

    return lines.join('\n');
  }

  /// `28/07`. A mensagem não usa a formatação da interface para não depender
  /// da camada de apresentação.
  String _dayMonth(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';
}
