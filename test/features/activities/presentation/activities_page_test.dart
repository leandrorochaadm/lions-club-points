import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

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
  slug: 'lions-ji-parana-7k2m',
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
  _SpyActivityRepository({this.failure, this.attendance = const {}});

  final Failure? failure;

  /// Presenças por participação, para a ficha listar os nomes.
  final Map<String, Set<String>> attendance;
  int cancelCount = 0;

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async =>
      Result.success(attendance[activityId] ?? const {});

  @override
  Future<Result<Activity>> byId(String id) async =>
      Result.success(_activities.firstWhere((activity) => activity.id == id));

  @override
  Future<Result<void>> cancel(String id) async {
    cancelCount++;
    if (failure != null) return Result<void>.failure(failure!);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(
  _SpyActivityRepository repository, {
  Object? clubError,
  Object? activitiesError,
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
      return _activities;
    }),
    activityRepositoryProvider.overrideWithValue(repository),
    // A ficha lê os nomes dos presentes pelo usecase, que compõe as duas
    // leituras — por isso o teste sobrepõe os **repositórios**, e o caminho
    // exercitado é o de produção inteiro.
    memberRepositoryProvider.overrideWithValue(const _FakeMemberRepository()),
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

      expect(find.text('Cancelar "Reunião ordinária"?'), findsOneWidget);
      expect(
        find.textContaining('38 associados vão perder 10 pontos cada'),
        findsOneWidget,
      );
      expect(find.text('A atividade continua no histórico.'), findsNothing);
      expect(find.textContaining('continua no histórico'), findsOneWidget);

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
    await tester.tap(find.text('Sim, cancelar'));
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
    await tester.tap(find.text('Sim, cancelar'));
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
      await tester.tap(find.byKey(ActivitiesKeys.detailsCancel));
      await tester.pumpAndSettle();

      // A ficha sai de cena antes do diálogo: o segundo toque é o mesmo do
      // menu da linha, e nada acontece sem ele.
      expect(find.byKey(ActivitiesKeys.detailsSheet), findsNothing);
      expect(find.text('Cancelar "Reunião ordinária"?'), findsOneWidget);
      expect(repository.cancelCount, 0);

      await tester.tap(find.text('Sim, cancelar'));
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
        destinations: const ['/clube/participacoes/a1/editar'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reunião ordinária').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivitiesKeys.detailsEdit));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/participacoes/a1/editar'), findsOneWidget);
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

    expect(find.text('Nenhuma participação neste ano'), findsOneWidget);
    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);
  });

  testWidgets(
    'o botão de nova participação, na barra superior, leva ao formulário',
    (tester) async {
      final container = _container(_SpyActivityRepository());

      await pumpAppWithRouter(
        tester,
        const ActivitiesPage(),
        container: container,
        destinations: const ['/clube/participacoes/nova'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ActivitiesKeys.addButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/participacoes/nova'), findsOneWidget);
    },
  );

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
      destinations: const ['/clube/participacoes/nova'],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);

    // O próprio `EmptyView` é compartilhado (`core/ui/`) e não expõe uma
    // chave no botão; a ação é localizada pelo rótulo, que é o texto exibido.
    await tester.tap(find.text('Nova participação'));
    await tester.pumpAndSettle();

    expect(find.text('destino: /clube/participacoes/nova'), findsOneWidget);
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
