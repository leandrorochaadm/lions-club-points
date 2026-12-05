import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

/// Banco de demonstração em memória.
///
/// Existe para o app rodar **sem Supabase**, só para ver as telas. Não é
/// mocktail nem parte do aplicativo publicado: nada em `lib/main.dart` importa
/// este arquivo, e o entrypoint de demonstração é `lib/main_demo.dart`.
///
/// **Não é lugar de regra de negócio.** Ele ocupa a posição de `data/`: guarda
/// linhas e responde consultas. As decisões continuam onde estavam — quem
/// transforma pontuação em posição é `Ranking.from`, quem deriva o ano é
/// `LionsYear.fromDate`. O que existe aqui de "regra" é apenas o que a consulta
/// As oito causas globais do Lions Clubs International.
///
/// **Os mesmos nomes e a mesma ordem do banco** (`global_cause`, semeada em
/// `0001_schema.sql`). O demo existe para mostrar o aplicativo real; uma lista
/// diferente aqui é uma mentira barata que custa caro na primeira demonstração à
/// diretoria, quando alguém procura "Visão" e não encontra.
/// The default type born with the flag Conta na sequência, the same name the
/// trigger `seed_default_activity_types` marks. REQ-082
const String _meetingStreakTypeName = 'Reunião ordinária';

final List<GlobalCause> demoGlobalCauses = [
  const GlobalCause(id: 'causa-1', name: 'Câncer Infantil'),
  const GlobalCause(id: 'causa-2', name: 'Diabetes'),
  const GlobalCause(id: 'causa-3', name: 'Esforços Humanitários'),
  const GlobalCause(id: 'causa-4', name: 'Fome'),
  const GlobalCause(id: 'causa-5', name: 'Juventude'),
  const GlobalCause(id: 'causa-6', name: 'Meio Ambiente'),
  const GlobalCause(id: 'causa-7', name: 'Socorro em Catástrofes'),
  const GlobalCause(id: 'causa-8', name: 'Visão'),
];

/// ao Postgres também faria: filtrar quem concorre e somar as linhas.
class DemoStore {
  DemoStore._(this.club);

  /// Monta o clube de demonstração com dois anos leonísticos: o anterior já
  /// encerrado (para a faixa de resultado oficial aparecer) e o atual aberto.
  factory DemoStore.seed(DateTime now) {
    final store = DemoStore._(
      const Club(
        id: 'club-1',
        name: 'Lions Clube de Ji-Paraná',
        city: 'Ji-Paraná',
        state: 'RO',
        division: 'C',
        district: 'LD-6',
        cnpj: '12345678000199',
        address: 'Av. Marechal Rondon, 1000 — Centro',
        presidentName: 'Antônio Ribeiro',
        presidentWhatsApp: '69999990001',
        secretaryName: 'Marta Nogueira',
        secretaryWhatsApp: '69999990002',
        slug: 'modelo-7k2m',
      ),
    );
    store._seed(now);
    return store;
  }

  Club club;

  final List<Member> members = [];
  final List<ActivityType> activityTypes = [];
  final List<Activity> activities = [];
  final List<ActivityPoll> activityPolls = [];

  /// Poll answers by activity id, then by member id.
  final Map<String, Map<String, PollResponse>> pollResponses = {};
  final List<ClubAccess> accesses = [];

  /// Attendances waiting for the decision of the board.
  final List<PendingAttendance> pendingAttendances = [];

  /// Rejected attendances, which the board can still approve.
  final List<PendingAttendance> rejectedAttendances = [];

  /// Convite pendente do outro dirigente. Nulo até alguém emitir — é o que faz
  /// o cartão da tela de acessos ter os três estados na vitrine.
  PartnerInvite? partnerInvite;

  /// Convites de fundação da área do administrador.
  ///
  /// **Um em cada estado, de propósito.** É o que permite conferir a lista
  /// inteira de uma olhada, sem banco: pendente, vencido, cancelado, aceito sem
  /// clube ainda, e o que já fundou. Datas relativas a `DateTime.now()` para a
  /// vitrine não envelhecer.
  final List<AdminInvite> founderInvites = [
    AdminInvite(
      code: 'LIONS-PEND01',
      note: 'Lions Ji-Paraná — falei com o Carlos',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      expiresAt: DateTime.now().add(const Duration(days: 28)),
    ),
    AdminInvite(
      code: 'LIONS-ACEIT1',
      note: 'Lions Cacoal — indicação do distrito',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
      expiresAt: DateTime.now().add(const Duration(days: 20)),
      claimedAt: DateTime.now().subtract(const Duration(days: 1)),
      personName: 'Rita Prado',
    ),
    AdminInvite(
      code: 'LIONS-FUNDO1',
      note: 'Lions Vilhena',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      expiresAt: DateTime.now().subtract(const Duration(days: 30)),
      claimedAt: DateTime.now().subtract(const Duration(days: 55)),
      clubId: 'clube-vilhena',
      clubName: 'Lions Clube de Vilhena',
      personName: 'Marcos Aurélio',
    ),
    AdminInvite(
      code: 'LIONS-VENCI1',
      note: 'Lions Pimenta Bueno — não deu retorno',
      createdAt: DateTime.now().subtract(const Duration(days: 45)),
      expiresAt: DateTime.now().subtract(const Duration(days: 15)),
    ),
    AdminInvite(
      code: 'LIONS-CANCE1',
      note: 'Lions Rolim de Moura — mandei para o número errado',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
      expiresAt: DateTime.now().add(const Duration(days: 10)),
      revokedAt: DateTime.now().subtract(const Duration(days: 19)),
    ),
  ];

  /// Presença por atividade: ids dos associados marcados.
  final Map<String, Set<String>> attendance = {};

  /// Estado de cada ano leonístico, pelo ano de início.
  final Map<int, YearStatus> yearStatuses = {};

  /// Dirigentes por ano leonístico — o que os tira do ranking daquele ano.
  /// No banco isto é a tabela `term`.
  final Map<int, Set<String>> terms = {};

  var _sequence = 0;

  /// Ids legíveis e estáveis dentro da sessão: `atividade-7`.
  String nextId(String prefix) => '$prefix-${++_sequence}';

  // ── Leituras ─────────────────────────────────────────────────────────────

  Member? memberById(String id) => members.where((member) => member.id == id).firstOrNull;

  Activity? activityById(String id) {
    final found = activities.where((activity) => activity.id == id).firstOrNull;
    if (found == null) return null;
    return found.copyWith(attendanceCount: attendance[id]?.length ?? 0);
  }

  List<Activity> activitiesOfYear(LionsYear year) =>
      activities
          .where((activity) => activity.lionsYear == year)
          .map(
            (activity) => activity.copyWith(
              attendanceCount: attendance[activity.id]?.length ?? 0,
            ),
          )
          .toList()
        ..sort((a, b) => b.startDate.compareTo(a.startDate));

  YearStatus statusOf(LionsYear year) => yearStatuses[year.startYear] ?? YearStatus.open(year);

  /// Anos com participação lançada — os únicos que o filtro oferece.
  List<LionsYear> yearsWithActivity() =>
      {for (final activity in activities) activity.lionsYear.startYear}.map(LionsYear.new).toList()
        ..sort((a, b) => b.compareTo(a));

  /// Pontuações apuradas do ano: quem concorre e quanto somou.
  ///
  /// Fica fora quem saiu do clube e quem era dirigente naquele ano — a mesma
  /// elegibilidade que a consulta ao Postgres decide. Transformar isto em
  /// posição é do domínio, não daqui.
  List<MemberScore> scoresOf(LionsYear year) {
    final officers = terms[year.startYear] ?? const <String>{};
    final eligible = members.where(
      (member) => member.active && !officers.contains(member.id),
    );

    return eligible.map((member) {
      final entries = _entriesOf(member.id, year);
      return MemberScore(
        memberId: member.id,
        fullName: member.fullName,
        points: entries.fold(0, (sum, entry) => sum + entry.points),
        participations: entries.length,
      );
    }).toList();
  }

  /// Extrato de qualquer associado — inclusive dirigente e quem saiu.
  Statement? statementOf(String memberId, LionsYear year) {
    final member = memberById(memberId);
    if (member == null) return null;
    return Statement(
      memberId: member.id,
      memberName: member.fullName,
      year: year,
      entries: _entriesOf(memberId, year),
    );
  }

  /// Presenças em participações que ainda valem.
  ///
  /// **Uma fonte, e não duas.** Havia um segundo laço aqui, sobre os lançamentos
  /// avulsos, e ele era a prova em miniatura de que as duas tabelas eram a mesma
  /// coisa: as duas metades produziam a mesma `StatementEntry`, diferindo só no
  /// `kind` — que existia justamente para dizer de qual laço a linha tinha saído.
  List<StatementEntry> _entriesOf(String memberId, LionsYear year) => [
    for (final activity in activities)
      if (activity.lionsYear == year &&
          !activity.isCanceled &&
          (attendance[activity.id] ?? const <String>{}).contains(memberId))
        StatementEntry(
          date: activity.startDate,
          label: activity.name,
          points: activity.points,
          note: activity.note,
          cause: activity.globalCauseName,
        ),
  ];

  // ── Semente ──────────────────────────────────────────────────────────────

  void _seed(DateTime now) {
    final current = LionsYear.fromDate(now);
    final previous = current.previous;

    const names = [
      ('Antônio', 'Ribeiro'),
      ('Marta', 'Nogueira'),
      ('Carlos', 'Menezes'),
      ('Beatriz', 'Alencar'),
      ('Daniel', 'Furtado'),
      ('Eliane', 'Prado'),
      ('Fábio', 'Queiroz'),
      ('Gabriela', 'Sampaio'),
      ('Hélio', 'Barbosa'),
      ('Isabel', 'Coutinho'),
      ('João', 'Medeiros'),
      ('Lúcia', 'Andrade'),
      ('Marcos', 'Teixeira'),
    ];
    for (final (first, last) in names) {
      members.add(
        Member(
          id: nextId('associado'),
          clubId: club.id,
          firstName: first,
          lastName: last,
        ),
      );
    }
    // Quem saiu do clube: fica fora do ranking, mas o extrato continua.
    members[12] = members[12].copyWith(active: false);

    // Presidente e secretário do ano em andamento — fora do ranking de 2026.
    terms[current.startYear] = {members[0].id, members[1].id};
    // Na diretoria anterior eram outros dois: trocar a diretoria não altera o
    // ranking de um ano já encerrado.
    terms[previous.startYear] = {members[2].id, members[3].id};

    accesses.addAll([
      ClubAccess(
        id: nextId('acesso'),
        clubId: club.id,
        role: ClubRole.president,
        memberId: members[0].id,
        memberName: members[0].fullName,
        authUserId: 'user-presidente',
        identity: 'antonio.ribeiro@gmail.com',
      ),
      ClubAccess(
        id: nextId('acesso'),
        clubId: club.id,
        role: ClubRole.secretary,
        memberId: members[1].id,
        memberName: members[1].fullName,
        authUserId: 'user-secretario',
        identity: 'marta',
      ),
    ]);

    // **Treze tipos, três vagas abaixo do teto de 20.** O número é escolhido: o
    // demo precisa mostrar a tela de catálogo cheia — com rolagem, com descrições
    // de comprimentos diferentes — sem esconder o botão de adicionar, que é o que
    // se quer demonstrar. Os quatro últimos eram *motivos de pontos avulsos*
    // antes da unificação, e entram aqui sem distinção nenhuma: era o que a
    // refatoração afirmava, e o demo é onde isso se vê.
    // **Os dez padrão, com os mesmos nomes e valores do gatilho
    // `seed_default_activity_types`**, mais três que o clube criou por conta —
    // porque é isso que um clube com dois anos de uso tem: a lista de fábrica mais
    // o que ele acrescentou. Divergir dos nomes padrão faria o demo mostrar um
    // vocabulário que o clube real nunca vê.
    //
    // Treze, contra o teto de 20: a tela de catálogo aparece cheia, com rolagem e
    // descrições de comprimentos diferentes, e o botão de adicionar continua
    // habilitado — que é o que se quer demonstrar.
    for (final (name, description, points) in const [
      (
        'Reunião ordinária',
        'Reunião regular do clube. Presença conta cheia, mesmo chegando atrasado.',
        5,
      ),
      ('Reunião de diretoria', 'Reunião da diretoria do clube.', 3),
      (
        'Evento do clube',
        'Jantar, bingo, confraternização ou aniversário do clube, na cidade.',
        5,
      ),
      (
        'Representação do clube',
        'Representou o clube em solenidade ou convite de outra entidade, na própria cidade.',
        20,
      ),
      (
        'Evento fora da cidade',
        'Viajou para representar o clube: visita a outro clube, evento distrital, convenção. Conte onde e o que houve.',
        30,
      ),
      (
        'Divulgação do Lions',
        'Divulgou o Lions em espaço público: feira, escola, praça. Conte onde, como e o impacto.',
        30,
      ),
      (
        'Formação leonística',
        'Concluiu curso, seminário ou capacitação do Lions.',
        30,
      ),
      (
        'Trazer associado novo',
        'Indicou um associado que efetivou o ingresso no clube.',
        40,
      ),
      (
        'Iniciativa criativa',
        'Algo criativo alinhado aos princípios e à missão do Lions. Conte onde, como e o impacto.',
        40,
      ),
      (
        'Captação de recursos',
        'Conseguiu dinheiro, insumos, produtos ou patrocínio para o clube. Conte onde, como e o impacto.',
        50,
      ),
      (
        'Campanha comunitária',
        'Criou, organizou e realizou campanha de caridade, voluntariado ou ação em prol da comunidade. Conte onde, como e o impacto.',
        60,
      ),
      // Os três que este clube criou por conta.
      (
        'Participar de comissão',
        'Integrar comissão de trabalho do clube durante o ano.',
        15,
      ),
      ('Doação', 'Doação de bem ou valor a uma campanha do clube.', 10),
      (
        'Doação de sangue',
        'Doou sangue em campanha do clube ou por conta própria.',
        15,
      ),
    ]) {
      activityTypes.add(
        ActivityType(
          id: nextId('tipo'),
          clubId: club.id,
          name: name,
          description: description,
          defaultPoints: points,
          // REQ-082: like the trigger `seed_default_activity_types`, only
          // 'Reunião ordinária' is born counting in the meeting streak.
          countsForStreak: name == _meetingStreakTypeName,
        ),
      );
    }
    // Tipo que o clube deixou de oferecer: some dos lançamentos novos, continua
    // nas participações passadas. Sem descrição, de propósito — a tela precisa
    // ficar boa na linha que não tem a segunda linha.
    activityTypes.add(
      ActivityType(
        id: nextId('tipo'),
        clubId: club.id,
        name: 'Visita a outro clube',
        defaultPoints: 8,
        archivedAt: DateTime(previous.startYear, 9, 3),
      ),
    );

    _seedYear(current, monthsFrom: 7, count: 6);
    // No máximo 12: `monthsFrom + i` passa de 12 e o `DateTime` rola para o ano
    // civil seguinte — que é o certo para julho–junho, mas só até junho.
    _seedYear(previous, monthsFrom: 7, count: 12);
    _seedPendingAttendances(current, now);

    // Ano anterior encerrado: o ranking dele é resultado oficial e a escrita
    // está travada.
    yearStatuses[previous.startYear] = YearStatus(
      year: previous,
      closedAt: DateTime(current.startYear, 7, 5),
    );
  }

  /// Cria participações espalhadas pelo ano, com presença variada — o suficiente
  /// para haver empate no topo e gente com zero.
  void _seedYear(
    LionsYear year, {
    required int monthsFrom,
    required int count,
  }) {
    for (var i = 0; i < count; i++) {
      final type = activityTypes[i % 4];
      final month = monthsFrom + i;
      final date = DateTime(year.startYear, month, 4 + (i * 3) % 20);
      final activity = Activity(
        id: nextId('atividade'),
        clubId: club.id,
        activityTypeId: type.id,
        typeName: type.name,
        name: '${type.name} de ${_monthName(date.month)}',
        startDate: date,
        endDate: date,
        points: type.defaultPoints,
        // Uma cancelada por ano: o histórico fica, os pontos não contam.
        canceledAt: i == count - 2 ? DateTime(year.endYear, 6, 28) : null,
      );
      activities.add(activity);

      // Presença: os primeiros associados aparecem mais que os últimos, e o
      // último da lista não aparece em nenhuma — o ranking mostra quem tem zero.
      attendance[activity.id] = {
        for (var m = 0; m < members.length - 1; m++)
          if ((m + i) % (2 + m % 3) == 0) members[m].id,
      };
    }

    // **Participações de um só associado** — o que antes era lançamento avulso.
    // Continuam na massa porque são o caso extremo do formulário unificado: um
    // participante marcado entre dez, com observação e causa global. É por elas
    // que se vê se a tela ficou boa para os dois usos, ou só para marcar a
    // reunião cheia.
    // **Pelo nome, e não por índice.** Isto era `activityTypes[length - 5 + i]`, e
    // a fragilidade se provou: ao crescer o catálogo de 5 para 14 tipos, o índice
    // passou a apontar para 'Campanha comunitária' — que é justamente o oposto de
    // uma participação de um só associado.
    final individuais = [
      for (final nome in const [
        'Trazer associado novo',
        'Participar de comissão',
        'Doação',
        'Doação de sangue',
      ])
        activityTypes.firstWhere((type) => type.name == nome),
    ];

    for (var i = 0; i < 5; i++) {
      final type = individuais[i % individuais.length];
      final member = members[(i * 2 + 3) % (members.length - 1)];
      final date = DateTime(year.startYear, monthsFrom + i * 2, 12);
      final activity = Activity(
        id: nextId('participacao'),
        clubId: club.id,
        activityTypeId: type.id,
        typeName: type.name,
        name: type.name,
        startDate: date,
        endDate: date,
        points: type.defaultPoints,
        note: 'Lançado a partir da ata da reunião.',
        // Causa em parte delas, não em todas: a tela e o extrato têm de ficar
        // bons **com e sem** — e sem é o caso mais comum.
        globalCauseId: i.isEven ? demoGlobalCauses[i % demoGlobalCauses.length].id : null,
        globalCauseName: i.isEven ? demoGlobalCauses[i % demoGlobalCauses.length].name : null,
      );
      activities.add(activity);
      attendance[activity.id] = {member.id};
    }
  }

  /// Three attendances of two members in two activities of [year], the oldest marked 3 days before [now].
  void _seedPendingAttendances(LionsYear year, DateTime now) {
    final open = activities.where((activity) => activity.lionsYear == year && !activity.isCanceled).toList();
    for (final (activity, member, daysAgo) in [
      (open[0], members[4], 3),
      (open[0], members[5], 1),
      (open[1], members[4], 0),
    ]) {
      pendingAttendances.add(
        PendingAttendance(
          attendance: Attendance(
            id: nextId('presenca'),
            activityId: activity.id,
            memberId: member.id,
            day: activity.startDate,
            status: AttendanceStatus.pending,
            createdAt: now.toUtc().subtract(Duration(days: daysAgo)),
          ),
          member: member,
          activity: activity,
        ),
      );
    }
  }

  static String _monthName(int month) => const [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ][month - 1];
}
