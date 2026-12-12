import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';

import '../../../helpers/approval_reminder_subscription_fakes.dart';
import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/device_environment_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

/// Um clube realista: empate no topo, cauda longa e quem não pontuou.
///
/// Presidente e secretário do ano **não estão nesta lista** — o repositório já
/// os deixa de fora, porque a elegibilidade é decidida na consulta.
final _scores = [
  const MemberScore(
    memberId: 'm1',
    fullName: 'Maria Silva',
    points: 120,
    participations: 12,
  ),
  const MemberScore(
    memberId: 'm2',
    fullName: 'João Pereira',
    points: 115,
    participations: 13,
  ),
  const MemberScore(
    memberId: 'm3',
    fullName: 'Ana Costa',
    points: 115,
    participations: 13,
  ),
  const MemberScore(
    memberId: 'm4',
    fullName: 'Carlos Souza',
    points: 90,
    participations: 9,
  ),
  const MemberScore(
    memberId: 'm5',
    fullName: 'Zuleica Andrade',
    points: 0,
    participations: 0,
  ),
];

/// 25 pending attendances waiting for the board.
FakeAttendanceApprovalRepository _pendingAttendances() =>
    FakeAttendanceApprovalRepository()..pendingAttendances = pendingAttendancesOf(meeting, 25);

/// 2 pending membership requests waiting for the board.
FakeMembershipDecisionRepository _pendingRequests() =>
    FakeMembershipDecisionRepository()
      ..pendingResult = Result.success([
        requestCreatedAt('r1', DateTime(2026, 9, 9, 20)),
        requestCreatedAt('r2', DateTime(2026, 9, 9, 21)),
      ]);

/// Encontra as linhas do ranking dentro da lista de chave conhecida — a
/// enumeração usa o tipo só para ler cada `RankingEntry`, mas a lista em si é
/// localizada pela chave.
Finder get _rows => find.descendant(
  of: find.byKey(RankingKeys.list),
  matching: find.byType(RankingRow),
);

ProviderContainer _container({
  YearStatus? status,
  List<MemberScore>? scores,
  List<LionsYear> years = const [_year],
  bool withPendingApprovals = false,
  DeviceEnvironment? device,
  ApprovalReminderSubscriptionRepository? reminders,
}) => ProviderContainer(
  overrides: [
    if (withPendingApprovals) ...[
      attendanceApprovalRepositoryProvider.overrideWithValue(_pendingAttendances()),
      membershipDecisionRepositoryProvider.overrideWithValue(_pendingRequests()),
    ],
    if (device != null) deviceEnvironmentProvider.overrideWithValue(device),
    if (reminders != null) approvalReminderSubscriptionRepositoryProvider.overrideWithValue(reminders),
    // REQ-076: the public page reads the sign-in state to decide on the You card.
    isSignedInProvider.overrideWithValue(false),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => years),
    publicRankingProvider(_slug, _year).overrideWith(
      (ref) async => Ranking.from(
        year: _year,
        scores: scores ?? _scores,
        status: status ?? YearStatus.open(_year),
        // Espelha o que o provider real faz: o ano tem atividade se está na
        // lista de anos do clube. Assim o cenário do teste não pode ficar
        // incoerente com o que a tela veria em produção.
        hasActivity: years.contains(_year),
      ),
    ),
  ],
);

/// Tipos de atividade de sucesso — a tela nunca os lê; existem para nenhum
/// provider tocar o Supabase.
class _FakeActivityTypeRepository implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success([
    ActivityType(
      id: 't1',
      clubId: 'c1',
      name: 'Reunião ordinária',
      defaultPoints: 10,
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Nunca alcançado — existe só para nenhum provider tocar o Supabase.
class _UnreachableActivityRepository implements ActivityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Datasource que só responde `attendeesByActivity` — o que `exportYear`
/// alcança direto, sem passar por repositório.
class _SpyActivityDataSource implements ActivityRemoteDataSource {
  @override
  Future<Map<String, List<String>>> attendeesByActivity(
    String clubId,
    int startYear,
  ) async => {
    'a1': ['Maria Silva'],
  };

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Contêiner da tela logada (`ClubRankingPage`), com o clube e o ano prontos.
/// Sessão de mentira: para a tela do ranking só importa se o dirigente já leu
/// o aviso, e se a marcação chega a ser gravada.
class _FakeAuth implements AuthRepository {
  _FakeAuth(this.sawOfficerNotice);

  @override
  final bool sawOfficerNotice;

  var marcou = false;

  @override
  Future<Result<void>> markOfficerNoticeSeen() async {
    marcou = true;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// O acesso de quem está logado, para a faixa do dirigente.
const _myAccess = ClubAccess(
  id: 'ac1',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'oficial',
  memberName: 'Ana Dirigente',
  authUserId: 'u1',
);

ProviderContainer _clubContainer({
  YearStatus? status,
  List<MemberScore>? scores,
  List<LionsYear> years = const [_year],
  ActivityTypeRepository? activityTypes,
  ClubAccess? myAccess,
  bool sawOfficerNotice = true,
  AuthRepository? auth,
  bool withPendingApprovals = false,
  bool withPendingRequests = true,
  DeviceEnvironment? device,
  ApprovalReminderSubscriptionRepository? reminders,
  bool rankingLoads = true,
}) => ProviderContainer(
  overrides: [
    if (withPendingApprovals) ...[
      attendanceApprovalRepositoryProvider.overrideWithValue(_pendingAttendances()),
      membershipDecisionRepositoryProvider.overrideWithValue(
        withPendingRequests ? _pendingRequests() : FakeMembershipDecisionRepository(),
      ),
    ],
    if (device != null) ...[
      deviceEnvironmentProvider.overrideWithValue(device),
      // By default the reminder is already on, so the opt-in card stays out of the way.
      approvalReminderSubscriptionRepositoryProvider.overrideWithValue(
        reminders ?? (FakeApprovalReminderSubscriptionRepository()..isEnabledResult = const Result.success(true)),
      ),
    ],
    // O padrão é "já leu": o aviso do primeiro acesso é assunto de dois testes
    // só, e abri-lo em todos os outros roubaria o toque de cada um deles.
    authRepositoryProvider.overrideWithValue(auth ?? _FakeAuth(sawOfficerNotice)),
    // Sem isto o provider iria ao `authRepository` de verdade. O padrão é
    // "não sei quem é": nenhuma faixa de dirigente aparece.
    myClubAccessProvider(_club.id).overrideWith((ref) async => myAccess),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubYearsProvider(_club.id).overrideWith((ref) async => years),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) => rankingLoads
          ? Future.value(
              Ranking.from(
                year: _year,
                scores: scores ?? _scores,
                status: status ?? YearStatus.open(_year),
                hasActivity: years.contains(_year),
              ),
            )
          : Completer<Ranking>().future,
    ),
    activityTypeRepositoryProvider.overrideWithValue(
      activityTypes ?? _FakeActivityTypeRepository(),
    ),
    activityRepositoryProvider.overrideWithValue(
      _UnreachableActivityRepository(),
    ),
  ],
);

void main() {
  testWidgets('mostra o clube, o ano e todas as posições', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    // Nome curto no cabeçalho — ver `Club.shortName`.
    expect(find.text('Ji-Paraná'), findsOneWidget);
    expect(find.text('Ranking 2026-2027'), findsOneWidget);
    expect(_rows, findsNWidgets(5));
  });

  testWidgets('empatados dividem a posição, e a seguinte pula', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final positions = tester.widgetList<RankingRow>(_rows).map((row) => row.entry.position).toList();

    expect(positions, [1, 2, 2, 4, 5]);
  });

  testWidgets('quem tem zero aparece, no fim', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zuleica Andrade'), findsOneWidget);
    expect(find.text('0 pontos · 0 eventos'), findsOneWidget);
  });

  testWidgets('a ordem exibida é a do domínio', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final names = tester.widgetList<RankingRow>(_rows).map((row) => row.entry.fullName).toList();

    expect(names, [
      'Maria Silva',
      // Empate em pontos e participações: alfabético entre eles.
      'Ana Costa',
      'João Pereira',
      'Carlos Souza',
      'Zuleica Andrade',
    ]);
  });

  testWidgets('o visitante não vê as ações de quem lança', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    // Rule 16: the secondary actions live in the app bar menu, only on the board ranking.
    expect(find.byKey(RankingKeys.actionsMenu), findsNothing);
    expect(find.byKey(RankingKeys.newMeetingButton), findsNothing);
    // A tabela de pontos, essa sim, é pública.
    expect(find.byKey(RankingKeys.pointsTableButton), findsOneWidget);
  });

  testWidgets('o ano encerrado exibe a faixa de resultado oficial', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Resultado oficial'), findsOneWidget);
    expect(find.textContaining('30/06/2027'), findsOneWidget);
  });

  testWidgets('o ano reaberto troca a faixa, sem esconder a informação', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(
        status: YearStatus(
          year: _year,
          closedAt: DateTime(2027, 6, 30),
          reopenedAt: DateTime(2027, 7, 15),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Reaberto em 15/07/2027'), findsOneWidget);
  });

  testWidgets('com um ano só, o seletor não aparece', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(RankingKeys.yearSelector), findsNothing);
  });

  testWidgets(
    'com mais de um ano, escolher outro leva ao ranking daquele ano',
    (tester) async {
      await pumpAppWithRouter(
        tester,
        const PublicRankingPage(slug: _slug, year: _year),
        container: _container(years: const [_year, LionsYear(2025)]),
        destinations: const ['/c/:slug/:ano'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.yearSelector));
      await tester.pumpAndSettle();

      expect(find.text('2025-2026'), findsOneWidget);

      await tester.tap(find.text('2025-2026'));
      await tester.pumpAndSettle();

      expect(find.text('destino: /c/$_slug/2025-2026'), findsOneWidget);
    },
  );

  testWidgets('clube sem ninguém concorrendo mostra o estado vazio, e o '
      'título fala de associado — não de atividade', (tester) async {
    // O ranking traz todos os elegíveis, inclusive quem tem zero. Logo, lista
    // vazia nunca significa "sem atividade": significa que não há quem
    // concorra. Anunciar atividade aqui era falso no único caso em que este
    // estado aparece.
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(scores: const []),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nenhum associado concorrendo'), findsOneWidget);
    expect(find.textContaining('Nenhuma atividade'), findsNothing);
    expect(find.byKey(RankingKeys.list), findsNothing);
  });

  testWidgets('no acesso público, o vazio não manda cadastrar nada — quem '
      'olha não pode', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(scores: const []),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Cadastre'), findsNothing);
    expect(
      find.textContaining('Assim que o clube cadastrar os associados'),
      findsOneWidget,
    );
  });

  testWidgets('ano sem atividade avisa e oferece os anos que existem, em vez '
      'de listar todo mundo com zero', (tester) async {
    // A condição vizinha do estado vazio: há associados de sobra, e mesmo
    // assim não há ranking a mostrar. Antes, a tela devolvia a lista inteira
    // zerada — que se lê como apuração errada, não como ano sem movimento.
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const [LionsYear(2025)]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não há eventos no ano 2026-2027.'), findsOneWidget);
    expect(find.text('Anos com evento lançado:'), findsOneWidget);
    expect(find.byKey(RankingKeys.yearChip('2025-2026')), findsOneWidget);
    expect(find.byKey(RankingKeys.list), findsNothing);
  });

  testWidgets('tocar no ano oferecido pelo aviso de ano vazio leva para lá', (
    tester,
  ) async {
    // Cobre o segundo caminho de seleção de ano da tela: não pelo seletor
    // do topo, mas pelo chip oferecido no meio, quando o ano aberto está
    // vazio.
    await pumpAppWithRouter(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const [LionsYear(2025)]),
      destinations: const ['/c/:slug/:ano'],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(RankingKeys.yearChip('2025-2026')));
    await tester.pumpAndSettle();

    expect(find.text('destino: /c/$_slug/2025-2026'), findsOneWidget);
  });

  testWidgets('clube que nunca lançou nada não oferece ano nenhum', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(years: const []),
    );
    await tester.pumpAndSettle();

    expect(find.text('Não há eventos no ano 2026-2027.'), findsOneWidget);
    expect(
      find.text('Este clube ainda não lançou nenhum evento.'),
      findsOneWidget,
    );
    expect(find.byType(ActionChip), findsNothing);
  });

  testWidgets('ano com atividade e associados continua listando normalmente', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(_rows, findsNWidgets(5));
    expect(find.textContaining('Não há atividades'), findsNothing);
    expect(find.text('Nenhum associado concorrendo'), findsNothing);
  });

  testWidgets('só o primeiro lugar recebe o amarelo', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    final first = tester.widget<Text>(
      find.descendant(
        of: find.byKey(RankingKeys.row('m1')),
        matching: find.text('1º'),
      ),
    );
    final second = tester.widget<Text>(
      find.descendant(
        of: find.byKey(RankingKeys.row('m2')),
        matching: find.text('2º'),
      ),
    );

    final yellow = Theme.of(tester.element(find.byKey(RankingKeys.row('m1')))).colorScheme.secondary;
    expect(first.style?.color, yellow);
    expect(second.style?.color, isNot(yellow));
  });

  testWidgets('a tela cabe em 320 px', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    // Cobre o `onRetry` do `AsyncView` externo da tela pública — o clube em
    // si falhou, antes mesmo de o ranking ser buscado.
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: ProviderContainer(
        // Sem isto, o provider tenta de novo sozinho (com atraso) antes de
        // assentar em erro — o teste quer o primeiro erro, não a política de
        // retentativa do Riverpod.
        retry: (count, error) => null,
        overrides: [
          isSignedInProvider.overrideWithValue(false),
          publicClubProvider(
            _slug,
          ).overrideWith((ref) async => throw const NetworkFailure()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pump();
    await tester.pumpAndSettle();

    // O `invalidate` chamado pelo `onRetry` refaz a mesma leitura, que
    // continua falhando — o que importa aqui é que o botão não derruba a
    // tela.
    expect(tester.takeException(), isNull);
  });

  testWidgets('no acesso público, o botão da tabela de pontos leva até ela', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
      destinations: const ['/c/:slug/:ano/pontos'],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(RankingKeys.pointsTableButton));
    await tester.pumpAndSettle();

    expect(find.text('destino: /c/$_slug/2026-2027/pontos'), findsOneWidget);
  });

  testWidgets('no acesso público, quem não entrou vê o botão Entrar na barra de cima, que leva ao login', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
      path: '/c/$_slug/2026-2027',
      destinations: const ['/'],
    );
    await tester.pumpAndSettle();

    final button = find.byKey(RankingKeys.signInButton);
    expect(find.descendant(of: find.byType(AppBar), matching: button), findsOneWidget);
    expect(find.descendant(of: button, matching: find.textContaining('Entrar', findRichText: true)), findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('destino: /'), findsOneWidget);
  });

  testWidgets('no acesso público, tocar em um associado abre o extrato dele', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
      destinations: const ['/c/:slug/:ano/associado/:id'],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(RankingKeys.row('m1')));
    await tester.pumpAndSettle();

    expect(
      find.text('destino: /c/$_slug/2026-2027/associado/m1'),
      findsOneWidget,
    );
  });

  testWidgets(
    'falha ao carregar o ranking (já com o clube em mãos) oferece tentar '
    'de novo',
    (tester) async {
      // Diferente do teste anterior: aqui o clube carregou, e é o ranking em
      // si — a leitura interna, mais aninhada — que falha.
      await pumpApp(
        tester,
        const PublicRankingPage(slug: _slug, year: _year),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            isSignedInProvider.overrideWithValue(false),
            publicClubProvider(_slug).overrideWith((ref) async => _club),
            publicClubYearsProvider(
              _slug,
            ).overrideWith((ref) async => const [_year]),
            publicRankingProvider(
              _slug,
              _year,
            ).overrideWith((ref) async => throw const NetworkFailure()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  // REQ-038: a visitor of the public ranking never sees the number of pending approvals
  testWidgets('should not show the pending approvals count to visitors', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(withPendingApprovals: true),
    );
    await tester.pumpAndSettle();

    expect(_rows, findsNWidgets(5));
    expect(find.byKey(PendingApprovalsKeys.countCard), findsNothing);
    expect(find.textContaining('para aprovar'), findsNothing);
  });

  // REQ-040: a visitor of the public ranking on an iPhone sees no install guide
  testWidgets('should not show the iPhone install guide to visitors', (tester) async {
    final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);

    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(device: device),
    );
    await tester.pumpAndSettle();

    expect(_rows, findsNWidgets(5));
    expect(find.byKey(ApprovalNoticesKeys.installGuideCard), findsNothing);
    expect(device.markSeenCalls, 0);
  });

  // REQ-038, REQ-039, REQ-040, REQ-083: the board lands on the pending approvals (REQ-001), so its cards moved
  // there from the ranking.
  group('Aprovações pendentes da Diretoria', () {
    group('passo a passo do iPhone', () {
      final guide = find.byKey(ApprovalNoticesKeys.installGuideCard);

      // REQ-040: the president enters for the first time on an iPhone: 1 install guide shown
      testWidgets('should show the iPhone install guide once when the board enters on an iPhone for the first time', (
        tester,
      ) async {
        final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);

        await pumpApp(
          tester,
          const PendingApprovalsPage(),
          container: _clubContainer(withPendingApprovals: true, device: device),
        );
        await tester.pumpAndSettle();

        expect(guide, findsOneWidget);
        expect(find.descendant(of: guide, matching: find.text(S.installGuideTitle)), findsOneWidget);
        expect(device.markSeenCalls, 1);
        final count = find.byKey(PendingApprovalsKeys.countCard);
        expect(count, findsOneWidget);
        expect(tester.getTopLeft(count).dy, greaterThanOrEqualTo(tester.getBottomLeft(guide).dy));
      });

      // REQ-040: the president enters for the second time on the same iPhone: 0 install guides
      testWidgets('should not show the iPhone install guide on the second entry on the same iPhone', (tester) async {
        final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);
        await pumpApp(tester, const PendingApprovalsPage(), container: _clubContainer(device: device));
        await tester.pumpAndSettle();
        expect(guide, findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await pumpApp(tester, const PendingApprovalsPage(), container: _clubContainer(device: device));
        await tester.pumpAndSettle();

        expect(guide, findsNothing);
        expect(device.markSeenCalls, 1);
      });

      // REQ-040: the secretary enters for the first time on an Android phone: 0 install guides
      testWidgets('should not show the iPhone install guide on an Android phone', (tester) async {
        final device = FakeDeviceEnvironment(kind: DeviceKind.androidPhone);

        await pumpApp(
          tester,
          const PendingApprovalsPage(),
          container: _clubContainer(myAccess: _myAccess, device: device),
        );
        await tester.pumpAndSettle();

        expect(guide, findsNothing);
        expect(device.markSeenCalls, 0);
      });

      // REQ-040: the president on an iPhone without the app on the home screen: 0 phone notices, the number
      // "25 presenças para aprovar" on the home screen
      testWidgets('should show the pending approvals count with the iPhone install guide when the app is not on the '
          'home screen', (tester) async {
        final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);

        await pumpApp(
          tester,
          const PendingApprovalsPage(),
          container: _clubContainer(withPendingApprovals: true, withPendingRequests: false, device: device),
        );
        await tester.pumpAndSettle();

        expect(find.descendant(of: guide, matching: find.text(S.installGuideStep1)), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(PendingApprovalsKeys.countCard),
            matching: find.text('25 presenças para aprovar'),
          ),
          findsOneWidget,
        );
      });
    });

    // REQ-038: 25 pending attendances and 2 requests: the board sees "25 presenças e 2 cadastros para aprovar" on top of
    // the pending approvals (REQ-001: where the board lands)
    testWidgets('should show the pending approvals count to the board', (tester) async {
      await pumpApp(tester, const PendingApprovalsPage(), container: _clubContainer(withPendingApprovals: true));
      await tester.pumpAndSettle();

      final card = find.byKey(PendingApprovalsKeys.countCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('25 presenças e 2 cadastros para aprovar')),
        findsOneWidget,
      );
      // On top of the page, above the list.
      expect(tester.getTopLeft(card).dy, lessThan(tester.getTopLeft(find.byKey(PendingApprovalsKeys.list)).dy));
    });

    // REQ-039: the board on an Android phone without the reminder: the card sits above the number
    // "25 presenças e 2 cadastros para aprovar"
    testWidgets('should show the reminder card to the board on an Android phone', (tester) async {
      await pumpApp(
        tester,
        const PendingApprovalsPage(),
        container: _clubContainer(
          withPendingApprovals: true,
          device: FakeDeviceEnvironment(kind: DeviceKind.androidPhone),
          reminders: FakeApprovalReminderSubscriptionRepository(),
        ),
      );
      await tester.pumpAndSettle();

      final reminder = find.byKey(ApprovalNoticesKeys.reminderOptInCard);
      final count = find.byKey(PendingApprovalsKeys.countCard);
      expect(reminder, findsOneWidget);
      expect(
        find.descendant(of: count, matching: find.text('25 presenças e 2 cadastros para aprovar')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(count).dy, greaterThanOrEqualTo(tester.getBottomLeft(reminder).dy));
    });

    // REQ-038: the cards left the ranking.
    testWidgets('should show no count card on the board ranking', (tester) async {
      await pumpApp(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(withPendingApprovals: true, device: FakeDeviceEnvironment(kind: DeviceKind.iPhone)),
      );
      await tester.pumpAndSettle();

      expect(_rows, findsWidgets);
      expect(find.byKey(PendingApprovalsKeys.countCard), findsNothing);
      expect(find.byKey(ApprovalNoticesKeys.installGuideCard), findsNothing);
      expect(find.byKey(ApprovalNoticesKeys.reminderOptInCard), findsNothing);
    });
  });

  group('acesso logado (ClubRankingPage)', () {
    // REQ-039: a visitor on the public ranking: no reminder card
    testWidgets('should not show the reminder card to a visitor', (tester) async {
      final reminders = FakeApprovalReminderSubscriptionRepository();

      await pumpApp(
        tester,
        const PublicRankingPage(slug: _slug, year: _year),
        container: _container(
          device: FakeDeviceEnvironment(kind: DeviceKind.androidPhone),
          reminders: reminders,
        ),
      );
      await tester.pumpAndSettle();

      expect(_rows, findsNWidgets(5));
      expect(find.byKey(ApprovalNoticesKeys.reminderOptInCard), findsNothing);
      expect(reminders.isEnabledCalls, 0);
    });

    group('faixa do dirigente', () {
      testWidgets('aparece para quem não está na lista, e explica ao ser tocada', (tester) async {
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(myAccess: _myAccess),
        );
        await tester.pumpAndSettle();

        // Sucinta: uma linha só, porque o ranking é o que a pessoa veio ver.
        expect(find.text('Você não pontua neste ano'), findsOneWidget);

        await tester.tap(find.byKey(RankingKeys.officerBanner));
        await tester.pumpAndSettle();

        // A explicação inteira só no diálogo — e é a mesma dos convites.
        expect(find.byKey(RankingKeys.officerDialog), findsOneWidget);
        expect(
          find.textContaining('Não é desconfiança'),
          findsOneWidget,
        );
        expect(find.textContaining('volta a pontuar'), findsOneWidget);
      });

      testWidgets('no primeiro acesso o aviso abre sozinho e só sai pelo "Entendi"', (tester) async {
        final auth = _FakeAuth(false);
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(myAccess: _myAccess, auth: auth),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsOneWidget);

        // Tocar fora não fecha: é a única vez em que o sistema interrompe a
        // pessoa com isto, e sair sem ler gastaria a interrupção à toa.
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byKey(RankingKeys.officerDialog), findsOneWidget);

        await tester.tap(find.byKey(RankingKeys.officerDialogClose));
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsNothing);
        // Marcado na conta, não no aparelho: não volta no outro celular.
        expect(auth.marcou, isTrue);
        // E a faixa continua ali, para a dúvida que volta em outubro.
        expect(find.byKey(RankingKeys.officerBanner), findsOneWidget);
      });

      testWidgets('should keep the first access notice open when dragged down', (tester) async {
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(myAccess: _myAccess, sawOfficerNotice: false),
        );
        await tester.pumpAndSettle();

        await tester.fling(find.byKey(RankingKeys.officerDialog), const Offset(0, 500), 2000);
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsOneWidget);
      });

      testWidgets('sair e voltar para o ranking não reabre o aviso na mesma sessão', (tester) async {
        // Voltar do Perfil recria a tela do ranking. Se a marcação não ficou
        // salva (falha ao gravar, ou a demonstração), o aviso não pode abrir
        // de novo a cada volta.
        final showRanking = ValueNotifier(true);
        addTearDown(showRanking.dispose);
        await pumpApp(
          tester,
          ValueListenableBuilder<bool>(
            valueListenable: showRanking,
            builder: (context, show, _) => show ? const ClubRankingPage() : const SizedBox.shrink(),
          ),
          container: _clubContainer(myAccess: _myAccess, sawOfficerNotice: false),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(RankingKeys.officerDialogClose));
        await tester.pumpAndSettle();

        showRanking.value = false;
        await tester.pumpAndSettle();
        showRanking.value = true;
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsNothing);
        expect(find.byKey(RankingKeys.officerBanner), findsOneWidget);
      });

      testWidgets('quem já leu não é interrompido de novo', (tester) async {
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(myAccess: _myAccess),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsNothing);
        expect(find.byKey(RankingKeys.officerBanner), findsOneWidget);
      });

      testWidgets('quem está na lista não recebe o aviso nem no primeiro acesso', (tester) async {
        // A condição é sempre a mesma, do domínio: estar fora deste ranking.
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(
            myAccess: _myAccess.copyWith(memberId: 'm1'),
            sawOfficerNotice: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerDialog), findsNothing);
      });

      testWidgets('não aparece para quem está na lista', (tester) async {
        // O dirigente de um ano anterior concorre normalmente naquele ano: a
        // faixa some sozinha, sem a tela saber nada de mandato.
        await pumpApp(
          tester,
          const ClubRankingPage(),
          container: _clubContainer(
            myAccess: _myAccess.copyWith(memberId: 'm1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerBanner), findsNothing);
      });

      testWidgets('não aparece no acesso público', (tester) async {
        // No endereço público não há "você" — nem sessão para consultar.
        await pumpApp(
          tester,
          const PublicRankingPage(slug: _slug, year: _year),
          container: _container(),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RankingKeys.officerBanner), findsNothing);
      });
    });

    testWidgets('abre a tabela de pontos ao tocar no botão', (tester) async {
      await pumpAppWithRouter(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(),
        // A rota **logada**. Pela pública, voltar caía no ranking do visitante
        // — a mesma tela sem o menu. Ver
        // `test/core/routing/points_table_round_trip_test.dart`.
        destinations: const [Routes.pointsTable],
      );
      await tester.pumpAndSettle();

      // Rule 16: on the board ranking the points table is an item of the app bar menu.
      expect(find.byKey(RankingKeys.pointsTableButton), findsNothing);
      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(RankingKeys.pointsTableItem));
      await tester.pumpAndSettle();

      expect(find.text('destino: ${Routes.pointsTable}'), findsOneWidget);
    });

    testWidgets('tocar em um associado abre o extrato dele', (tester) async {
      await pumpAppWithRouter(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(),
        destinations: const ['/clube/associados/:id'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.row('m1')));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/associados/m1'), findsOneWidget);
    });

    testWidgets('trocar de ano no seletor navega para a rota do clube', (
      tester,
    ) async {
      await pumpAppWithRouter(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(years: const [_year, LionsYear(2025)]),
        destinations: const ['/clube'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.yearSelector));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025-2026'));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube'), findsOneWidget);
    });

    testWidgets('falha ao carregar o clube atual oferece tentar de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ClubRankingPage(),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            currentClubProvider.overrideWith(
              (ref) async => throw const NetworkFailure(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('falha ao carregar o ranking do clube (já com o clube em mãos) '
        'oferece tentar de novo', (tester) async {
      await pumpApp(
        tester,
        const ClubRankingPage(),
        container: ProviderContainer(
          retry: (count, error) => null,
          overrides: [
            nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
            currentClubProvider.overrideWith((ref) async => _club),
            clubYearsProvider(
              _club.id,
            ).overrideWith((ref) async => const [_year]),
            clubRankingProvider(
              _club.id,
              _year,
            ).overrideWith((ref) async => throw const NetworkFailure()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('copiar para o WhatsApp coloca o texto do ranking na área de '
        'transferência', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await pumpApp(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(RankingKeys.copyItem));
      await tester.pumpAndSettle();

      expect(copied, contains('Maria Silva'));
      expect(
        find.text('Ranking copiado. Abra o WhatsApp e cole no grupo.'),
        findsOneWidget,
      );
    });

    testWidgets('navegador que bloqueia a cópia orienta a copiar à mão', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(code: 'permission-denied');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await pumpApp(
        tester,
        const ClubRankingPage(),
        container: _clubContainer(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(RankingKeys.copyItem));
      await tester.pumpAndSettle();

      // **Mudou o desfecho, e para melhor.** Antes saía um aviso dizendo para
      // selecionar o texto do ranking — que não está na tela em forma copiável:
      // ele é uma lista de widgets, não o texto montado para o WhatsApp. A
      // orientação era impossível de seguir. Agora `copyToClipboard` abre o
      // diálogo com o texto pronto e selecionável.
      expect(find.byKey(CopyKeys.manualDialog), findsOneWidget);
      final texto = tester.widget<SelectableText>(find.byKey(CopyKeys.manualText));
      expect(texto.data, contains('Maria Silva'));
    });

    testWidgets('baixar planilha lê as fontes e não derruba a tela', (
      tester,
    ) async {
      final activities = [
        Activity(
          id: 'a1',
          clubId: 'c1',
          activityTypeId: 't1',
          typeName: 'Reunião ordinária',
          name: 'Reunião ordinária',
          date: DateTime(2026, 9, 10),
          points: 10,
        ),
      ];

      final withActivities = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
          currentClubProvider.overrideWith((ref) async => _club),
          clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
          clubRankingProvider(_club.id, _year).overrideWith(
            (ref) async => Ranking.from(
              year: _year,
              scores: _scores,
              status: YearStatus.open(_year),
              hasActivity: true,
            ),
          ),
          activityTypeRepositoryProvider.overrideWithValue(
            _FakeActivityTypeRepository(),
          ),
          activityRepositoryProvider.overrideWithValue(
            _UnreachableActivityRepository(),
          ),
          clubActivitiesProvider(
            _club.id,
            _year,
          ).overrideWith((ref) async => activities),
          activityRemoteDataSourceProvider.overrideWithValue(
            _SpyActivityDataSource(),
          ),
        ],
      );

      await pumpApp(tester, const ClubRankingPage(), container: withActivities);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(RankingKeys.downloadItem));
      await tester.pumpAndSettle();

      // O download em si não tem efeito na VM — o alvo é web. O que se
      // afirma é que o caminho inteiro correu sem exceção e sem mensagem de
      // erro, tocando o botão real da tela, não um substituto de teste.
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Não foi possível'), findsNothing);
    });

    // Rule 16: the secondary actions of the board ranking are in the app bar menu
    testWidgets('should show copy, sheet and points table in the app bar menu on the board ranking', (tester) async {
      await pumpApp(tester, const ClubRankingPage(), container: _clubContainer());
      await tester.pumpAndSettle();

      expect(find.byKey(RankingKeys.pointsTableButton), findsNothing);
      expect(find.text(S.copyToWhatsApp), findsNothing);
      expect(find.text(S.downloadSheet), findsNothing);

      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pumpAndSettle();

      final items = [RankingKeys.copyItem, RankingKeys.downloadItem, RankingKeys.pointsTableItem];
      for (final item in items) {
        expect(find.byKey(item), findsOneWidget);
        expect(find.descendant(of: find.byKey(item), matching: find.byType(Icon)), findsOneWidget);
      }
      expect(find.text(S.copyToWhatsApp), findsOneWidget);
      expect(find.text(S.downloadSheet), findsOneWidget);
      expect(find.text(S.pointsTable), findsOneWidget);
    });

    testWidgets('should disable copy and sheet while the ranking loads', (tester) async {
      await pumpApp(tester, const ClubRankingPage(), container: _clubContainer(rankingLoads: false));
      await tester.pump();
      await tester.pump();

      await tester.tap(find.byKey(RankingKeys.actionsMenu));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      bool enabled(Key item) => tester.widget<PopupMenuItem<Object?>>(find.byKey(item)).enabled;
      expect(enabled(RankingKeys.copyItem), isFalse);
      expect(enabled(RankingKeys.downloadItem), isFalse);
      expect(enabled(RankingKeys.pointsTableItem), isTrue);
    });

    // The last member and "Atualizado em" stay above the floating button
    testWidgets('should keep the last row clear of the floating button', (tester) async {
      await pumpApp(tester, const ClubRankingPage(), container: _clubContainer());
      await tester.pumpAndSettle();

      await tester.drag(find.byKey(RankingKeys.list), const Offset(0, -5000));
      await tester.pumpAndSettle();

      final fab = tester.getRect(find.byKey(RankingKeys.newMeetingButton));
      final last = tester.getRect(_rows.last);
      expect(last.bottom, lessThanOrEqualTo(fab.top));
      expect(tester.getRect(find.textContaining('Atualizado em')).bottom, lessThanOrEqualTo(fab.top));
    });

    // The ranking of a phone with a notch and a gesture bar
    testWidgets('should keep the ranking inside the safe area', (tester) async {
      await pumpApp(
        tester,
        const MediaQuery(
          data: MediaQueryData(size: Size(360, 780), padding: EdgeInsets.only(top: 47, bottom: 34)),
          child: ClubRankingPage(),
        ),
        container: _clubContainer(),
      );
      await tester.pumpAndSettle();

      expect(
        find.ancestor(of: find.byKey(RankingKeys.list), matching: find.byType(SafeArea)),
        findsWidgets,
      );
      await tester.drag(find.byKey(RankingKeys.list), const Offset(0, -5000));
      await tester.pumpAndSettle();
      final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getRect(find.textContaining('Atualizado em')).bottom, lessThanOrEqualTo(height - 34));
    });
  });

  // REQ-007: the public ranking keeps the points table button in the body, with no menu and no floating button
  testWidgets('should keep the points table button and no actions menu on the public ranking', (tester) async {
    await pumpApp(
      tester,
      const PublicRankingPage(slug: _slug, year: _year),
      container: _container(),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(RankingKeys.pointsTableButton), findsOneWidget);
    expect(find.byKey(RankingKeys.actionsMenu), findsNothing);
    expect(find.byKey(RankingKeys.newMeetingButton), findsNothing);
  });
}
