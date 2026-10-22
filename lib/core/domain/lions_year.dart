/// Ano leonístico: o ano oficial do Lions, de 1º de julho a 30 de junho.
///
/// **É derivado da data da participação, nunca escolhido pelo usuário** — porque
/// participações entram com data retroativa, lançadas a partir das atas, e o ano a
/// que pertencem é o da data em que aconteceram, não o do momento do
/// lançamento.
///
/// Identificado pelo ano de início: `LionsYear(2026)` é o ano `2026-2027`, que
/// vai de 01/07/2026 a 30/06/2027.
class LionsYear implements Comparable<LionsYear> {
  /// Cria o ano leonístico que **começa** em [startYear].
  const LionsYear(this.startYear);

  /// Deriva o ano leonístico de uma data.
  ///
  /// A virada é 1º de julho: 30/06/2027 pertence a `2026-2027`; 01/07/2027
  /// pertence a `2027-2028`.
  factory LionsYear.fromDate(DateTime date) => LionsYear(date.month >= _firstMonth ? date.year : date.year - 1);

  /// Ano leonístico em andamento em [now].
  factory LionsYear.current(DateTime now) => LionsYear.fromDate(now);

  /// Lê o formato usado na URL e na interface, `2026-2027`.
  ///
  /// Devolve `null` para qualquer coisa fora desse formato — inclusive
  /// `2026-2028`, que é um intervalo que não existe. Quem chama decide o que
  /// fazer com o `null`; na rota pública, redireciona para o ano em andamento.
  static LionsYear? tryParse(String value) {
    final match = RegExp(r'^(\d{4})-(\d{4})$').firstMatch(value.trim());
    if (match == null) return null;
    final start = int.parse(match.group(1)!);
    final end = int.parse(match.group(2)!);
    if (end != start + 1) return null;
    return LionsYear(start);
  }

  /// Anos distintos, do mais novo para o mais antigo.
  static List<LionsYear> distinctDescending(Iterable<int> startYears) =>
      (startYears.toSet().toList()..sort((a, b) => b.compareTo(a))).map(LionsYear.new).toList();

  /// Julho: mês em que o ano leonístico começa.
  static const int _firstMonth = 7;

  /// Ano civil de início — `2026` para o ano `2026-2027`.
  final int startYear;

  /// Ano civil de término — `2027` para o ano `2026-2027`.
  int get endYear => startYear + 1;

  /// Primeiro instante do ano: 1º de julho.
  DateTime get start => DateTime(startYear, _firstMonth);

  /// Último dia do ano: 30 de junho.
  DateTime get end => DateTime(endYear, _firstMonth, 0);

  /// Rótulo exibido e usado na URL: `2026-2027`.
  String get label => '$startYear-$endYear';

  /// O ano leonístico seguinte.
  LionsYear get next => LionsYear(startYear + 1);

  /// O ano leonístico anterior.
  LionsYear get previous => LionsYear(startYear - 1);

  /// `true` se [date] cai dentro deste ano leonístico.
  bool contains(DateTime date) => LionsYear.fromDate(date) == this;

  @override
  int compareTo(LionsYear other) => startYear.compareTo(other.startYear);

  bool operator <(LionsYear other) => startYear < other.startYear;

  bool operator >(LionsYear other) => startYear > other.startYear;

  @override
  bool operator ==(Object other) => other is LionsYear && other.startYear == startYear;

  @override
  int get hashCode => startYear.hashCode;

  @override
  String toString() => label;
}
