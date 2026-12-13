import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppFab, AppListView, StaggeredEntrance;
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';

import '../../../helpers/activity_poll_fakes.dart';
import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/feedback_finders.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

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
  slug: 'modelo-7k2m',
);

final _activities = [
  Activity(
    id: 'a1',
    clubId: 'c1',
    activityTypeId: 't1',
    typeName: 'Reunião ordinária',
    name: 'Reunião ordinária',
    date: DateTime(2026, 9, 10),
    points: 10,
    attendanceCount: 38,
  ),
  Activity(
    id: 'a2',
    clubId: 'c1',
    activityTypeId: 't2',
    typeName: 'Evento',
    name: 'Jantar beneficente',
    date: DateTime(2026, 8, 12),
    points: 20,
    attendanceCount: 22,
    canceledAt: DateTime(2026, 8, 20),
    note: 'Arrecadamos 120 kg de alimentos no salão da paróquia.',
    globalCauseId: 'g1',
    globalCauseName: 'Combate à fome',
  ),
];

final _meeting1208 = Activity(
  id: 'a3',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de 12/08',
  startDate: DateTime(2026, 8, 12),
  points: 10,
  attendanceCount: 25,
);

final _meeting1208Canceled = _meeting1208.copyWith(canceledAt: DateTime(2026, 8, 12, 21));

const _confirmationText = 'O cancelamento não pode ser desfeito. Cancelar o evento?';

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Zuleica', lastName: 'Alves'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Bruno', lastName: 'Lima'),
];

/// Lista de associados do clube. Só `list` é usado: a ficha lê nomes.
class _FakeMemberRepository implements MemberRepository {
  const _FakeMemberRepository();

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success(_members);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Repositório que registra o cancelamento e pode ser mandado a falhar.
class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({this.failure, this.attendance = const {}, List<Activity>? activities})
    : activities = activities ?? _activities;

  final Failure? failure;

  /// Activities known to the repository, read by [byId].
  final List<Activity> activities;

  /// Presenças por participação, para a ficha listar os nomes.
  final Map<String, Set<String>> attendance;
  int cancelCount = 0;
  final List<String> canceledIds = [];
  int createCount = 0;

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async =>
      Result.success(attendance[activityId] ?? const {});

  @override
  Future<Result<Activity>> byId(String id) async =>
      Result.success(activities.firstWhere((activity) => activity.id == id));

  @override
  Future<Result<void>> cancel(String id) async {
    cancelCount++;
    canceledIds.add(id);
    if (failure != null) return Result<void>.failure(failure!);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    createCount++;
    return Result.success(
      Activity(
        id: 'new',
        clubId: clubId,
        activityTypeId: activityTypeId,
        typeName: 'Reunião ordinária',
        name: name,
        startDate: date,
        points: points,
        note: note,
        globalCauseId: globalCauseId,
      ),
    );
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Poll of the activity a1, for the details sheet (REQ-067).
final ActivityPoll _poll = ActivityPoll(id: 'p1', activityId: 'a1', deadline: DateTime.utc(2026, 9, 9, 21));

ProviderContainer _container(
  _SpyActivityRepository repository, {
  Object? clubError,
  Object? activitiesError,
  List<Activity>? activities,
  FakeAttendanceApprovalRepository? attendances,
  ActivityPoll? poll,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    clubActivitiesProvider('c1', _year).overrideWith((ref) async {
      if (activitiesError != null) throw activitiesError;
      return activities ?? _activities;
    }),
    activityRepositoryProvider.overrideWithValue(repository),
    // A ficha lê os nomes dos presentes pelo usecase, que compõe as duas
    // leituras — por isso o teste sobrepõe os **repositórios**, e o caminho
    // exercitado é o de produção inteiro.
    memberRepositoryProvider.overrideWithValue(const _FakeMemberRepository()),
    attendanceApprovalRepositoryProvider.overrideWithValue(attendances ?? FakeAttendanceApprovalRepository()),
    membershipDecisionRepositoryProvider.overrideWithValue(FakeMembershipDecisionRepository()),
    // The details sheet asks whether the activity has a poll (REQ-067).
    activityPollRepositoryProvider.overrideWithValue(FakeActivityPollRepository()..existing = poll),
  ],
);

void main() {
  testWidgets('lista as participações do ano com participantes e pontos', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
    expect(find.text('2026-2027 · 2 no ano'), findsOneWidget);
    expect(find.text('10/09 · 38 participantes · 10 pts'), findsOneWidget);
  });

  testWidgets('a linha mostra de que tipo foi a participação', (tester) async {
    // O nome deixou de ser semeado com o nome do tipo, então 'Jantar
    // beneficente' não revela sozinho se valeu como evento ou como reunião — e
    // é o tipo que decide os pontos.
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    // Duas: o nome desta participação coincide com o do tipo, e agora ele
    // aparece nos dois lugares — título e linha do tipo.
    expect(find.text('Reunião ordinária'), findsNWidgets(2));
    // Com observação, ela vem depois do tipo, na mesma linha.
    expect(
      find.text('Evento · Arrecadamos 120 kg de alimentos no salão da paróquia.'),
      findsOneWidget,
    );
  });

  testWidgets('a atividade cancelada aparece com a palavra CANCELADA', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('CANCELADA'), findsOneWidget);
  });

  testWidgets(
    'cancelar mostra quantos perdem pontos e espera o segundo toque',
    (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(repository),
      );
      await tester.pumpAndSettle();

      // Menu da atividade que ainda vale.
      await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
      await tester.pumpAndSettle();

      expect(find.textContaining(_confirmationText), findsOneWidget);
      expect(
        find.textContaining('38 associados vão perder 10 pontos cada'),
        findsOneWidget,
      );
      expect(find.text('A atividade continua no histórico.'), findsNothing);
      expect(find.textContaining('continua no histórico'), findsNothing);

      // Nada acontece sem o segundo toque.
      expect(repository.cancelCount, 0);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(repository.cancelCount, 0);
    },
  );

  testWidgets('o segundo toque cancela de fato', (tester) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
    await tester.pumpAndSettle();
    await holdToConfirm(tester, find.text(S.holdToCancelActivity));
    await tester.pumpAndSettle();

    expect(repository.cancelCount, 1);
  });

  testWidgets('cancelamento que falha mostra a mensagem, sem derrubar a tela', (
    tester,
  ) async {
    // A atividade continua listada — o erro aparece ao lado da ação que
    // falhou, não em tela cheia.
    final repository = _SpyActivityRepository(failure: const NetworkFailure());
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
    await tester.pumpAndSettle();
    await holdToConfirm(tester, find.text(S.holdToCancelActivity));
    await tester.pumpAndSettle();

    expect(repository.cancelCount, 1);
    expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    // A lista continua na tela, com a participação ainda visível.
    expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
  });

  testWidgets('a participação já cancelada não oferece cancelar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a2')));
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.menuCancel('a2')), findsNothing);
    // Editar continua oferecido: cancelada continua no histórico, e corrigir a
    // data ou o nome dela é legítimo.
    expect(find.byKey(ActivitiesKeys.menuEdit('a2')), findsOneWidget);
  });

  testWidgets('should list activities with AppListView', (tester) async {
    await pumpApp(tester, const ActivitiesPage(), container: _container(_SpyActivityRepository()));
    await tester.pumpAndSettle();

    expect(tester.widget(find.byKey(ActivitiesKeys.list)), isA<AppListView>());
    for (final activity in _activities) {
      expect(
        find.ancestor(of: find.text(activity.name).first, matching: find.byType(StaggeredEntrance)),
        findsOneWidget,
      );
    }
  });

  group('confirmação do cancelamento do evento', () {
    Future<void> pumpMeeting(WidgetTester tester, _SpyActivityRepository repository) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(repository, activities: repository.activities),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openCancelDialog(WidgetTester tester) async {
      await tester.tap(find.byKey(ActivitiesKeys.menu('a3')));
      await tester.pumpAndSettle();
      expect(find.text('Cancelar evento'), findsOneWidget);
      await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a3')));
      await tester.pumpAndSettle();
    }

    // REQ-074: the board taps "Cancelar evento" on the 12/08 meeting and confirms: 1 activity canceled.
    testWidgets('REQ-074: confirmar o cancelamento da reunião de 12/08 cancela 1 evento', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208]);
      await pumpMeeting(tester, repository);
      await openCancelDialog(tester);

      final dialog = confirmDialogFinder;
      expect(find.descendant(of: dialog, matching: find.text('Reunião de 12/08')), findsOneWidget);
      expect(find.textContaining('25 associados vão perder 10 pontos cada.'), findsOneWidget);
      expect(find.textContaining(_confirmationText), findsOneWidget);
      expect(find.textContaining('continua no histórico'), findsNothing);
      expect(repository.cancelCount, 0);

      await holdToConfirm(tester, find.text(S.holdToCancelActivity));
      await tester.pumpAndSettle();

      expect(repository.cancelCount, 1);
      expect(repository.canceledIds, ['a3']);
    });

    // REQ-074: a single tap on the confirm button is not a confirmation
    testWidgets('REQ-074: só tocar no botão de confirmar não cancela o evento', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208]);
      await pumpMeeting(tester, repository);
      await openCancelDialog(tester);

      await tester.tap(inConfirmDialog(find.text(S.holdToCancelActivity)));
      await tester.pumpAndSettle();

      expect(repository.cancelCount, 0);
      expect(confirmDialogFinder, findsOneWidget);
    });

    // REQ-074: the confirm button asks to be held
    testWidgets('REQ-074: o botão do diálogo pede para segurar', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208]);
      await pumpMeeting(tester, repository);
      await openCancelDialog(tester);

      expect(S.holdToCancelActivity, 'Segure para cancelar');
      expect(inConfirmDialog(find.text(S.holdToCancelActivity)), findsOneWidget);
    });

    // REQ-054: the board cancels the 12/08 meeting: the pending approvals are read again
    testWidgets('REQ-054: cancelar o evento recarrega as aprovações pendentes', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208]);
      final attendances = FakeAttendanceApprovalRepository();
      final container = _container(repository, activities: repository.activities, attendances: attendances);
      await pumpApp(tester, const ActivitiesPage(), container: container);
      container.listen(pendingApprovalsProvider, (_, _) {});
      await tester.pumpAndSettle();
      expect(attendances.pendingCalls, 1);

      await openCancelDialog(tester);
      await holdToConfirm(tester, find.text(S.holdToCancelActivity));
      await tester.pumpAndSettle();

      expect(repository.canceledIds, ['a3']);
      expect(attendances.pendingCalls, 2);
    });

    // REQ-074: the board taps "Cancelar evento" and does not confirm: 0 activities canceled.
    testWidgets('REQ-074: sem confirmar, nenhum evento é cancelado', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208]);
      await pumpMeeting(tester, repository);
      await openCancelDialog(tester);

      expect(find.textContaining(_confirmationText), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(repository.cancelCount, 0);
      expect(confirmDialogFinder, findsNothing);
      expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
    });

    // REQ-074: 12/08 meeting canceled by mistake: 0 options to reactivate it.
    testWidgets('REQ-074: evento cancelado não oferece reativar', (tester) async {
      final repository = _SpyActivityRepository(activities: [_meeting1208Canceled]);
      await pumpMeeting(tester, repository);

      await tester.tap(find.byKey(ActivitiesKeys.menu('a3')));
      await tester.pumpAndSettle();

      expect(find.byType(PopupMenuItem<String>), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.menuEdit('a3')), findsOneWidget);
      expect(find.text('Cancelar evento'), findsNothing);
      expect(find.textContaining(RegExp('[Rr]eativ')), findsNothing);

      // Closes the menu before opening the details sheet.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reunião de 12/08'));
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsSheet), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsEdit), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsCancel), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.textContaining(RegExp('[Rr]eativ')), findsNothing);
    });

    // REQ-074: 12/08 meeting canceled by mistake: the board registers 1 new activity on 12/08.
    test('REQ-074: após cancelar por engano, 1 evento novo é cadastrado em 12/08', () async {
      final repository = _SpyActivityRepository(activities: [_meeting1208Canceled]);

      final result = await SaveActivity(repository)(
        ActivityDraft(
          clubId: 'c1',
          activityTypeId: 't1',
          name: 'Reunião de 12/08',
          points: 10,
          participantIds: const {},
          startDate: DateTime(2026, 8, 12),
        ),
      );

      expect(result, isA<Success<String>>());
      expect(result.valueOrNull, 'new');
      expect(repository.createCount, 1);
      expect((await repository.byId('a3')).valueOrNull?.canceledAt, DateTime(2026, 8, 12, 21));
    });
  });

  group('ficha da participação', () {
    testWidgets('toque na linha abre a ficha com a observação inteira', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jantar beneficente'));
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsSheet), findsOneWidget);
      // Na lista o texto vem cortado em uma linha; na ficha, inteiro — e é o
      // widget da ficha que o teste lê, não o da linha atrás dela.
      final note = tester.widget<Text>(find.byKey(ActivitiesKeys.detailsNote));
      expect(
        note.data,
        'Arrecadamos 120 kg de alimentos no salão da paróquia.',
      );
    });

    testWidgets('a ficha diz tipo, data completa, pontos e participantes', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.text('Reunião ordinária'), findsWidgets);
      // A lista mostra `10/09`, porque o ano está no cabeçalho dela; a ficha
      // se abre sem esse contexto e traz a data completa.
      expect(find.text('10/09/2026'), findsOneWidget);
      expect(find.text('10 pontos'), findsOneWidget);
      // A contagem vem no título da seção dos presentes, acima dos nomes.
      expect(find.text('Participantes · 38 participantes'), findsOneWidget);
      expect(find.text('Ativa'), findsOneWidget);
      // Sem causa global, a linha não existe — em vez de ficar em branco.
      expect(find.text('Combate à fome'), findsNothing);
    });

    testWidgets('a ficha da cancelada traz a causa e não oferece cancelar', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jantar beneficente'));
      await tester.pumpAndSettle();

      expect(find.text('Combate à fome'), findsOneWidget);
      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsCancel), findsNothing);
      // Editar continua: cancelada segue no histórico, e corrigir nome ou data
      // dela é legítimo.
      expect(find.byKey(ActivitiesKeys.detailsEdit), findsOneWidget);
    });

    testWidgets('participação sem observação diz que não tem', (tester) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.text('Sem observação.'), findsOneWidget);
    });

    // REQ-074: the board taps "Cancelar evento" on the details sheet and confirms: 1 activity canceled.
    testWidgets('o botão cancelar da ficha pede a confirmação', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byKey(ActivitiesKeys.detailsCancel), matching: find.text('Cancelar evento')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ActivitiesKeys.detailsCancel));
      await tester.pumpAndSettle();

      // A ficha sai de cena antes do diálogo: o segundo toque é o mesmo do
      // menu da linha, e nada acontece sem ele.
      expect(find.byKey(ActivitiesKeys.detailsSheet), findsNothing);
      expect(find.textContaining(_confirmationText), findsOneWidget);
      expect(repository.cancelCount, 0);

      await holdToConfirm(tester, find.text(S.holdToCancelActivity));
      await tester.pumpAndSettle();

      expect(repository.cancelCount, 1);
    });

    testWidgets('lista os presentes por nome, em ordem alfabética', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        // A lista da tela mostra só a contagem; os nomes são leitura da ficha.
        container: _container(
          _SpyActivityRepository(
            attendance: const {
              'a1': {'m1', 'm2'},
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsParticipants), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsNoParticipants), findsNothing);
      expect(find.byKey(ActivitiesKeys.detailsParticipant('m1')), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsParticipant('m2')), findsOneWidget);

      // 'Bruno Lima' antes de 'Zuleica Alves' — a ordem é do usecase, e a tela
      // não reordena por conta própria.
      final bruno = tester.getTopLeft(find.text('Bruno Lima')).dy;
      final zuleica = tester.getTopLeft(find.text('Zuleica Alves')).dy;
      expect(bruno, lessThan(zuleica));
    });

    testWidgets('participação sem chamada marcada explica, sem lista vazia', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsNoParticipants), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsParticipants), findsNothing);
    });

    testWidgets('a folha acompanha o conteúdo, sem ocupar a tela toda', (
      tester,
    ) async {
      // Dois presentes: a ficha é baixa. `Flexible` + `mainAxisSize.min` é o que
      // garante isto — com `Expanded`, ela viria com o teto inteiro e o rodapé
      // separado do conteúdo por um vão vazio.
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(
          _SpyActivityRepository(
            attendance: const {
              'a1': {'m1', 'm2'},
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      final sheet = tester.getSize(find.byKey(ActivitiesKeys.detailsSheet));
      final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(sheet.height, lessThan(screen * 0.85));
    });

    testWidgets('o botão editar da ficha leva ao formulário', (tester) async {
      await pumpAppWithRouter(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository()),
        destinations: const ['/clube/eventos/a1/editar'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivitiesKeys.detailsEdit));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/eventos/a1/editar'), findsOneWidget);
    });

    // REQ-067: the board opens the poll result from the details of an activity that has a poll
    testWidgets('should show the see poll button when the activity has a poll', (tester) async {
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository(), poll: _poll),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsPoll), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ActivitiesKeys.detailsPoll),
          matching: find.text('Ver enquete'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
    });

    // REQ-067: an activity without a poll has no poll result to open
    testWidgets('should hide the see poll button when the activity has no poll', (tester) async {
      await pumpApp(tester, const ActivitiesPage(), container: _container(_SpyActivityRepository()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();

      expect(find.byKey(ActivitiesKeys.detailsSheet), findsOneWidget);
      expect(find.byKey(ActivitiesKeys.detailsPoll), findsNothing);
      expect(find.text('Ver enquete'), findsNothing);
    });

    // REQ-067: tapping see poll opens the poll result of the activity
    testWidgets('should open the poll result from the details', (tester) async {
      await pumpAppWithRouter(
        tester,
        const ActivitiesPage(),
        container: _container(_SpyActivityRepository(), poll: _poll),
        destinations: const ['/clube/eventos/a1/enquete'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivitiesKeys.detailsPoll));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/eventos/a1/enquete'), findsOneWidget);
    });
  });

  testWidgets('ano sem participação explica e oferece a ação seguinte', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubActivitiesProvider('c1', _year).overrideWith((ref) async => []),
      ],
    );

    await pumpApp(tester, const ActivitiesPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.text(S.activitiesEmptyTitle), findsOneWidget);
    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);
  });

  // Rule 16: "Novo evento" is the floating button
  testWidgets(
    'should open the activity form from the floating button',
    (tester) async {
      final container = _container(_SpyActivityRepository());

      await pumpAppWithRouter(
        tester,
        const ActivitiesPage(),
        container: container,
        destinations: const ['/clube/eventos/novo'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ActivitiesKeys.addButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/eventos/novo'), findsOneWidget);
    },
  );

  testWidgets('should have no add button in the app bar', (tester) async {
    await pumpApp(tester, const ActivitiesPage(), container: _container(_SpyActivityRepository()));
    await tester.pumpAndSettle();

    final fab = find.byKey(ActivitiesKeys.addButton);
    expect(tester.widget(fab), isA<AppFab>());
    expect(find.descendant(of: fab, matching: find.text(S.newActivity)), findsOneWidget);
    expect(S.newActivity, 'Novo evento');
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton)), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: fab), findsNothing);
  });

  testWidgets('a ação do estado vazio também leva ao formulário', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubActivitiesProvider('c1', _year).overrideWith((ref) async => []),
      ],
    );

    await pumpAppWithRouter(
      tester,
      const ActivitiesPage(),
      container: container,
      destinations: const ['/clube/eventos/novo'],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);

    // O próprio `EmptyView` é compartilhado (`core/ui/`) e não expõe uma
    // chave no botão; a ação é localizada pelo rótulo, que é o texto exibido.
    // The floating button has the same label, so look only inside the empty view.
    await tester.tap(
      find.descendant(of: find.byKey(ActivitiesKeys.emptyAddAction), matching: find.text(S.newActivity)),
    );
    await tester.pumpAndSettle();

    expect(find.text('destino: /clube/eventos/novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(
        _SpyActivityRepository(),
        clubError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    // Ao tentar de novo, o mesmo erro volta — a tela continua consistente.
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar as atividades oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(
        _SpyActivityRepository(),
        activitiesError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
