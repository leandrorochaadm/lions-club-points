import 'dart:async';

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
import 'package:lions_club_points/features/activities/presentation/pages/attendance_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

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

final _activity = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião ordinária',
  date: DateTime(2026, 9, 10),
  points: 10,
);

final _members = [
  for (final name in [
    'Ana Costa',
    'Carlos Souza',
    'João Pereira',
    'Maria Silva',
  ])
    Member(
      id: name,
      clubId: 'c1',
      firstName: name.split(' ').first,
      lastName: name.split(' ').last,
    ),
];

/// Repositório que registra o que foi salvo e pode ser mandado a falhar.
///
/// Com [gated], a resposta só chega quando o teste chamar [responder]. É o que
/// permite observar a tela **durante** o envio — onde ficam o duplo toque e a
/// saída no sucesso. Sem isso, o `AsyncLoading` e o resultado caem no mesmo
/// quadro e a barra nunca reconhece a conclusão (ver
/// `test/core/ui/submit_bar_test.dart`).
class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({this.failure, this.gated = false});

  final Failure? failure;
  final bool gated;

  Set<String>? savedIds;
  int saveCount = 0;

  final _pendentes = <Completer<Result<void>>>[];

  /// Libera todos os envios em andamento com o resultado configurado.
  void responder() {
    final resultado = failure != null
        ? Result<void>.failure(failure!)
        : const Result<void>.success(null);
    for (final pendente in _pendentes) {
      if (!pendente.isCompleted) pendente.complete(resultado);
    }
    _pendentes.clear();
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    saveCount++;
    savedIds = presentMemberIds;

    if (gated) {
      final pendente = Completer<Result<void>>();
      _pendentes.add(pendente);
      return pendente.future;
    }

    if (failure != null) return Result<void>.failure(failure!);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(
  _SpyActivityRepository repository, {
  YearStatus? yearStatus,
  Set<String>? saved,
  Object? activityError,
  Object? membersError,
  Object? attendanceError,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => _club),
    activityByIdProvider('a1').overrideWith((ref) async {
      if (activityError != null) throw activityError;
      return _activity;
    }),
    activeMembersProvider('c1').overrideWith((ref) async {
      if (membersError != null) throw membersError;
      return _members;
    }),
    activityAttendanceProvider('a1').overrideWith((ref) async {
      if (attendanceError != null) throw attendanceError;
      return saved ?? <String>{};
    }),
    yearStatusProvider('c1', const LionsYear(2026)).overrideWith(
      (ref) async => yearStatus ?? YearStatus.open(const LionsYear(2026)),
    ),
    activityRepositoryProvider.overrideWithValue(repository),
  ],
);

void main() {
  testWidgets('lista os associados em ordem alfabética', (tester) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    final names = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .whereType<String>()
        .where((text) => text.contains(' '))
        .where((text) => _members.any((member) => member.fullName == text))
        .toList();

    expect(names, ['Ana Costa', 'Carlos Souza', 'João Pereira', 'Maria Silva']);
  });

  testWidgets('o contador do topo acompanha a marcação', (tester) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 de 4 presentes'), findsOneWidget);

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.pump();

    expect(find.text('1 de 4 presentes'), findsOneWidget);
  });

  testWidgets(
    'marcar todos e desmarcar os faltantes resolve em poucos toques',
    (tester) async {
      // É o requisito mais crítico da 1ª versão: 40 associados com 5 faltas em
      // 6 toques.
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const AttendancePage(activityId: 'a1'),
        container: _container(repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AttendanceKeys.markAllButton));
      await tester.pump();
      expect(find.text('4 de 4 presentes'), findsOneWidget);

      await tester.tap(find.byKey(AttendanceKeys.row('João Pereira')));
      await tester.pump();
      expect(find.text('3 de 4 presentes'), findsOneWidget);

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pumpAndSettle();

      expect(repository.savedIds, {'Ana Costa', 'Carlos Souza', 'Maria Silva'});
    },
  );

  testWidgets('desmarcar todos e marcar os poucos presentes também resolve', (
    tester,
  ) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AttendanceKeys.markAllButton));
    await tester.pump();
    await tester.tap(find.byKey(AttendanceKeys.unmarkAllButton));
    await tester.pump();
    expect(find.text('0 de 4 presentes'), findsOneWidget);

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(repository.savedIds, {'Ana Costa'});
  });

  testWidgets('a linha inteira é tocável, não só a caixinha', (tester) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    // Toca no nome, longe da caixa — a linha inteira, e não a `Text`, dispara
    // a marcação.
    await tester.tap(find.byKey(AttendanceKeys.row('Maria Silva')));
    await tester.pump();

    expect(find.text('1 de 4 presentes'), findsOneWidget);
  });

  testWidgets('tocar diretamente na caixinha também marca', (tester) async {
    // A linha inteira é tocável, mas a caixa continua reagindo sozinha — é o
    // caminho de quem usa leitor de tela e alcança o `Checkbox` direto.
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AttendanceKeys.checkbox('Ana Costa')));
    await tester.pump();

    expect(find.text('1 de 4 presentes'), findsOneWidget);
  });

  testWidgets('falha ao salvar MANTÉM a marcação na tela', (tester) async {
    // O caso mais crítico da tela: o secretário está de pé, na frente de
    // todos. Perder a marcação seria recomeçar a chamada.
    final repository = _SpyActivityRepository(failure: const NetworkFailure());

    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.tap(find.byKey(AttendanceKeys.row('Maria Silva')));
    await tester.pump();
    expect(find.text('2 de 4 presentes'), findsOneWidget);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    // A marcação continua exatamente como estava...
    expect(find.text('2 de 4 presentes'), findsOneWidget);
    // ...a mensagem aparece ao lado da ação que falhou...
    expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    // ...e a tela do formulário continua de pé, com o botão pronto para tentar
    // de novo.
    expect(find.byKey(SubmitBarKeys.submit), findsOneWidget);
  });

  testWidgets('ano encerrado desabilita o envio antes do toque', (
    tester,
  ) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(
        repository,
        yearStatus: YearStatus(
          year: const LionsYear(2026),
          closedAt: DateTime(2027, 6, 30),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // O motivo fica visível antes de o usuário tentar.
    expect(find.textContaining('foi encerrado'), findsOneWidget);

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(repository.saveCount, 0);
  });

  testWidgets('marcação já salva vem carregada ao abrir a tela', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(
        _SpyActivityRepository(),
        saved: const {'Ana Costa', 'Maria Silva'},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 de 4 presentes'), findsOneWidget);
  });

  testWidgets('duplo toque não salva a chamada duas vezes', (tester) async {
    // Presença lançada em dobro é pontuação errada no ranking, e ninguém
    // descobre na hora: aparece semanas depois, na premiação.
    final repository = _SpyActivityRepository(gated: true);

    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    // O botão está ocupado, mas continua com a mesma chave.
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(repository.saveCount, 1);

    repository.responder();
    await tester.pumpAndSettle();
  });

  testWidgets('salvar com sucesso confirma e sai da tela', (tester) async {
    // Formulário que fica igual depois de salvar faz o secretário salvar de
    // novo — e é assim que a chamada entra duas vezes.
    final repository = _SpyActivityRepository(gated: true);

    // A tela chama `Navigator.maybePop()` no sucesso: precisa de uma rota
    // abaixo para ter para onde voltar.
    await pumpAppWithRouter(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AttendanceKeys.row('Ana Costa')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    repository.responder();
    await tester.pumpAndSettle();

    // A confirmação aparece…
    expect(find.text('Presença salva.'), findsOneWidget);
    // …e a marcação foi enviada como estava.
    expect(repository.savedIds, {'Ana Costa'});
  });

  testWidgets('falha ao carregar a atividade oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(
        _SpyActivityRepository(),
        activityError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar os associados oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(
        _SpyActivityRepository(),
        membersError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar quem já está marcado oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(
        _SpyActivityRepository(),
        attendanceError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('sem associados ativos, a tela explica o estado vazio', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith((ref) async => _club),
          activityByIdProvider('a1').overrideWith((ref) async => _activity),
          activeMembersProvider('c1').overrideWith((ref) async => []),
          activityAttendanceProvider(
            'a1',
          ).overrideWith((ref) async => <String>{}),
          yearStatusProvider(
            'c1',
            const LionsYear(2026),
          ).overrideWith((ref) async => YearStatus.open(const LionsYear(2026))),
          activityRepositoryProvider.overrideWithValue(
            _SpyActivityRepository(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nenhum associado cadastrado'), findsOneWidget);
  });

  testWidgets('a tela cabe em 360 px sem rolagem horizontal', (tester) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
      size: const Size(360, 780),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a tela cabe em 320 px, largura de celular antigo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AttendancePage(activityId: 'a1'),
      container: _container(_SpyActivityRepository()),
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
