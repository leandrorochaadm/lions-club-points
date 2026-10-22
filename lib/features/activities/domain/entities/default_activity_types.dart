/// Os tipos de atividade com que todo clube nasce.
///
/// Três nomes são fixos por contrato: **Reunião ordinária**, **Evento do clube**
/// e **Campanha comunitária**. O documento de requisitos promete que o clube
/// nasce com eles, e o atalho "nova reunião" procura o tipo pelo nome exato
/// (`StartQuickMeeting.defaultTypeName`, o primeiro da lista). Renomear faz o
/// atalho cair no primeiro tipo da lista, criando uma "reunião" com outro nome e
/// outra pontuação.
///
/// Onze, contra o teto de `ActivityType.maxOfferedPerClub`: sobram nove vagas
/// para o clube criar as dele.
abstract final class DefaultActivityTypes {
  static const List<({String name, int points, String description})> all = [
    (
      name: 'Reunião ordinária',
      points: 5,
      description: 'Reunião regular do clube. Presença conta cheia, mesmo chegando atrasado.',
    ),
    (
      name: 'Reunião de diretoria',
      points: 3,
      description: 'Reunião da diretoria do clube.',
    ),
    (
      name: 'Evento do clube',
      points: 5,
      description: 'Jantar, bingo, confraternização ou aniversário do clube, na cidade.',
    ),
    (
      name: 'Representação do clube',
      points: 20,
      description: 'Representou o clube em solenidade ou convite de outra entidade, na própria cidade.',
    ),
    (
      name: 'Evento fora da cidade',
      points: 30,
      description:
          'Viajou para representar o clube: visita a outro clube, evento distrital, convenção. Conte onde e o que houve.',
    ),
    (
      name: 'Divulgação do Lions',
      points: 30,
      description: 'Divulgou o Lions em espaço público: feira, escola, praça. Conte onde, como e o impacto.',
    ),
    (
      name: 'Formação leonística',
      points: 30,
      description: 'Concluiu curso, seminário ou capacitação do Lions.',
    ),
    (
      name: 'Trazer associado novo',
      points: 40,
      description: 'Indicou um associado que efetivou o ingresso no clube.',
    ),
    (
      name: 'Iniciativa criativa',
      points: 40,
      description: 'Algo criativo alinhado aos princípios e à missão do Lions. Conte onde, como e o impacto.',
    ),
    (
      name: 'Captação de recursos',
      points: 50,
      description: 'Conseguiu dinheiro, insumos, produtos ou patrocínio para o clube. Conte onde, como e o impacto.',
    ),
    (
      name: 'Campanha comunitária',
      points: 60,
      description:
          'Criou, organizou e realizou campanha de caridade, voluntariado ou ação em prol da comunidade. Conte onde, como e o impacto.',
    ),
  ];
}
