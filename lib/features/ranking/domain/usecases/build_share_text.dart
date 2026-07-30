import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

/// Monta a mensagem do ranking pronta para colar no grupo do WhatsApp.
///
/// O formato é conteúdo de negócio, não de tela — o clube leria a mesma
/// mensagem impressa. Por isso mora no domínio, com teste próprio, e não
/// dentro do botão de copiar.
///
/// Regras do requisito:
///
/// - **três primeiras posições**, não três nomes: empatados na última
///   posição entram todos (ver [Ranking.topPositions]);
/// - **linguagem para leigo**: quem lê é o associado no grupo, não o
///   secretário — a mensagem não usa `ranking`, `link`, `posição`, `app` nem
///   `ano leonístico`;
/// - **cada colocado separado por linha em branco**: em tela estreita o
///   WhatsApp quebra a linha do associado em duas, e sem a separação as
///   posições se misturam num bloco ilegível;
/// - **o endereço vai com `https://` e sozinho na linha, sem ponto final** —
///   é o que garante que o WhatsApp o transforme em algo tocável; sem o
///   esquema a detecção depende do TLD (`.dev` costuma falhar) e pontuação
///   colada no fim entra na URL e a quebra;
/// - o rodapé avisa que o endereço **nunca muda** e que abre sem senha;
/// - quando todos os associados cabem nas três primeiras posições, a lista
///   já está completa na mensagem e a frase muda — dizer "veja a lista
///   completa no endereço" seria mentira.
class BuildShareText {
  const BuildShareText();

  /// Quantas **posições** a mensagem traz.
  ///
  /// Três, e não cinco nem dez: o texto é colado num grupo de WhatsApp, onde
  /// mensagem longa é rolada sem ser lida. O pódio é o que interessa ao grupo;
  /// quem quer a lista inteira toca no endereço, que vai logo abaixo.
  static const int limit = 3;

  String call({
    required Ranking ranking,
    required String clubName,
    required String link,
    required DateTime updatedAt,
  }) {
    final shown = ranking.topPositions(limit);
    final complete = shown.length == ranking.entries.length;

    final lines = <String>[
      // O troféu está no modelo aprovado da mensagem. A regra "nada de emoji"
      // vale para a interface, onde existe `Icons.*` e o desenho precisa
      // acompanhar o tema; no WhatsApp não há ícone de tema a seguir.
      '🏆 Pontos dos associados — ano ${ranking.year.label}',
      clubName,
      'Atualizado em ${_dayMonth(updatedAt)}',
      '',
      for (final entry in shown) ...[
        '${entry.position}º  ${entry.fullName} — ${entry.points} pontos '
            '(${entry.participations} '
            '${entry.participations == 1 ? 'participação' : 'participações'})',
        '',
      ],
      if (complete) ...[
        'Esta é a lista completa dos associados.',
        'Os pontos mudam ao longo do ano. Para ver como está agora,',
        'toque no endereço abaixo:',
      ] else ...[
        'Aqui estão os $limit primeiros lugares.',
        'Para ver todos os associados e quantos pontos cada um tem,',
        'toque no endereço abaixo. Ele abre a lista completa no seu celular:',
      ],
      '',
      link,
      '',
      'Este endereço é sempre o mesmo. Pode guardar no seu celular',
      'e voltar quando quiser, sem senha.',
    ];

    return lines.join('\n');
  }

  /// `28/07`. A mensagem não usa a formatação da interface para não depender
  /// da camada de apresentação.
  String _dayMonth(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}';
}
