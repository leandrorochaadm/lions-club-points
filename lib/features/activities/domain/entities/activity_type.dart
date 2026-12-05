import 'package:freezed_annotation/freezed_annotation.dart';

part 'activity_type.freezed.dart';

/// Categoria de participação criada pelo clube, com valor padrão em pontos.
///
/// Todo clube nasce com três: Reunião ordinária, Evento e Campanha — para o
/// secretário lançar a primeira participação sem precisar criar nenhuma.
///
/// **É o catálogo único.** Até esta refatoração havia dois — tipos de atividade e
/// motivos de pontos avulsos —, com duas tabelas e duas telas de manutenção. O
/// que os separava era só o número de participantes do lançamento, e isso é
/// característica do lançamento, não da categoria.
@freezed
abstract class ActivityType with _$ActivityType {
  const factory ActivityType({
    required String id,
    required String clubId,
    required String name,
    required int defaultPoints,

    /// Frase curta que explica o tipo a quem não o cadastrou.
    ///
    /// Aparece na tabela de pontos **pública** e abaixo do dropdown no
    /// formulário: é texto para o associado, não nota interna do secretário.
    String? description,

    /// Preenchido quando o tipo deixa de ser oferecido.
    ///
    /// Não existe exclusão: as participações passadas mantêm o tipo que tinham,
    /// e o tipo apenas some dos lançamentos novos.
    DateTime? archivedAt,

    /// Conta na sequência: a participação deste tipo entra na Sequência de
    /// reuniões. Só a Diretoria do Clube troca a marca.
    // REQ-082
    @Default(false) bool countsForStreak,
  }) = _ActivityType;

  const ActivityType._();

  /// Teto de tipos **oferecidos** por clube.
  ///
  /// Existe para a tabela de pontos continuar legível: quarenta tipos deixam de
  /// ser uma tabela e viram um catálogo que ninguém lê. E porque o formulário de
  /// participação carrega o catálogo inteiro num dropdown — sem teto, a tela
  /// mais usada do secretário vira uma rolagem infinita.
  ///
  /// Conta só os oferecidos: arquivado não ocupa vaga. É o invariante que o
  /// gatilho `activity_type_limit` guarda no banco, e que os quatro lugares
  /// deste aplicativo precisam respeitar do mesmo jeito.
  static const int maxOfferedPerClub = 20;

  /// Menor pontuação que um tipo — e uma participação — pode valer.
  ///
  /// **Zero não é pontuação, é ausência dela.** Um tipo que vale zero apareceria
  /// na tabela de pontos pública convidando o associado a participar de algo que
  /// não conta, e um lançamento de zero ponto engorda a contagem de participações
  /// sem somar nada — o que muda o desempate do ranking em favor de quem lançou
  /// mais nadas. Negativo seria punição, e punir não está no regulamento do clube.
  ///
  /// O banco garante o mesmo, por `check (points > 0)` e
  /// `check (default_points > 0)`. A duplicação é a de sempre: o banco é o
  /// guardião, isto é a expressão em Dart — e é ela que permite a recusa chegar
  /// com o campo apontado, em vez de virar "confira os dados informados".
  static const int minPoints = 1;

  /// `true` quando [points] é pontuação válida. A tela **pergunta** isto em vez
  /// de comparar com zero por conta própria.
  static bool isValidPoints(int points) => points >= minPoints;

  /// `true` quando o tipo ainda pode ser escolhido numa participação nova.
  bool get isOffered => archivedAt == null;

  /// Quantos tipos oferecidos há em [types] — a contagem que o teto usa.
  ///
  /// Mora aqui, e não em cada chamador, porque o "só oferecidos" é a parte do
  /// invariante que se esquece: contar a lista inteira faz o teto barrar um
  /// clube que ainda tem vaga, e o secretário fica sem saída sem entender por
  /// quê.
  static int countOffered(Iterable<ActivityType> types) => types.where((t) => t.isOffered).length;

  /// `true` quando o clube ainda pode criar tipo. A tela **pergunta** isto ao
  /// domínio para desabilitar o botão antes do toque, em vez de decidir sozinha.
  static bool canOfferMore(Iterable<ActivityType> types) => countOffered(types) < maxOfferedPerClub;

  /// Os tipos na ordem em que são lidos: **alfabética**.
  ///
  /// A ordem é do requisito, e não escolha de layout — o documento de negócio pede
  /// a tabela de pontos "em ordem alfabética". Ela vale nos quatro lugares em que o
  /// catálogo aparece: a tela de manutenção, o dropdown do formulário, a tabela de
  /// pontos pública e a logada.
  ///
  /// **Estava garantida em três critérios diferentes**, e nenhum era o domínio: o
  /// `order by` do Postgres na consulta pública, o `order('name')` do PostgREST na
  /// leitura logada, e um `compareTo` **sem** `toLowerCase` no demo. O terceiro
  /// divergia dos outros dois de verdade: um tipo escrito 'doação' aparecia depois
  /// de todos os que começam com maiúscula, só no demo.
  ///
  /// `toLowerCase()` antes de comparar, pelo mesmo motivo de
  /// `GlobalCause.sortedByName` e de `PointsTable.from`: sem ele, `compareTo`
  /// ordena por código de caractere e toda maiúscula vem antes de qualquer
  /// minúscula. E o nome do tipo é escrito pelo clube, que digita como quiser.
  static List<ActivityType> sortedByName(Iterable<ActivityType> types) =>
      [...types]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}
