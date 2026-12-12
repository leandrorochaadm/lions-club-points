import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSelectableTile;

import '../../../helpers/pump_app.dart';

/// O formulário único: lançar, editar e marcar presença numa tela só.
///
/// Absorveu `attendance_page_test.dart` e `bonus_form_test.dart`. Os casos que
/// estavam espalhados nos três — semente, duplo toque, ano encerrado, "erro não
/// limpa o formulário" — passaram a valer uma vez, aqui.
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

const _types = [
  ActivityType(
    id: 't1',
    clubId: 'c1',
    name: 'Reunião ordinária',
    description: 'Reunião regular do clube.',
    defaultPoints: 10,
  ),
  // **Sem descrição, de propósito**: é o caso em que a linha de apoio não deve
  // aparecer nem deixar espaço vazio.
  _semDescricao,
];

/// Tipo sem descrição, nomeado à parte para poder ser usado sozinho num `const`.
const _semDescricao = ActivityType(
  id: 't2',
  clubId: 'c1',
  name: 'Evento',
  defaultPoints: 20,
);

/// **Fora de ordem de propósito.** A ordem no dropdown é responsabilidade do
/// domínio, e um teste que já recebesse a lista ordenada não provaria nada.
const _causes = [
  GlobalCause(id: 'causa-8', name: 'Visão'),
  GlobalCause(id: 'causa-4', name: 'Fome'),
  GlobalCause(id: 'causa-1', name: 'Câncer Infantil'),
  GlobalCause(id: 'causa-5', name: 'Juventude'),
];

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza'),
  Member(id: 'm3', clubId: 'c1', firstName: 'Maria', lastName: 'Silva'),
];

final _activity = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't2',
  typeName: 'Evento',
  name: 'Feirão da Cidadania',
  date: DateTime(2026, 5, 20),
  points: 25,
  note: 'na praça central',
  globalCauseId: 'causa-5',
  globalCauseName: 'Juventude',
);

/// Repositório que registra o que foi salvo e pode ser mandado a falhar.
///
/// Com [gated], a resposta só chega quando o teste chamar [responder] — é o que
/// permite observar a tela **durante** o envio (duplo toque, botão ocupado).
class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({
    this.failure,
    this.attendanceFailure,
    this.gated = false,
  });

  final Failure? failure;
  final Failure? attendanceFailure;
  final bool gated;

  int createCount = 0;
  int updateCount = 0;
  int attendanceCount = 0;

  ({String activityTypeId, String name, DateTime date, int points, String? note, String? causeId})? lastArgs;
  Set<String>? lastParticipants;

  final _pendentes = <Completer<Result<Activity>>>[];

  void responder() {
    final resultado = failure != null ? Result<Activity>.failure(failure!) : Result<Activity>.success(_activity);
    for (final pendente in _pendentes) {
      if (!pendente.isCompleted) pendente.complete(resultado);
    }
    _pendentes.clear();
  }

  Future<Result<Activity>> _handle() {
    if (gated) {
      final pendente = Completer<Result<Activity>>();
      _pendentes.add(pendente);
      return pendente.future;
    }
    if (failure != null) {
      return Future.value(Result<Activity>.failure(failure!));
    }
    return Future.value(Result<Activity>.success(_activity));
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
  }) {
    createCount++;
    lastArgs = (
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      causeId: globalCauseId,
    );
    return _handle();
  }

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) {
    updateCount++;
    lastArgs = (
      activityTypeId: activityTypeId,
      name: name,
      date: date,
      points: points,
      note: note,
      causeId: globalCauseId,
    );
    return _handle();
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    attendanceCount++;
    lastParticipants = presentMemberIds;
    if (attendanceFailure case final failure?) return Result<void>.failure(failure);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(
  _SpyActivityRepository repository, {
  YearStatus? yearStatus,
  Object? clubError,
  Object? typesError,
  Object? activityError,
  Object? membersError,
  Object? causesError,
  List<ActivityType>? types,
  List<Member>? members,
  Set<String> present = const {'m1'},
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
    offeredActivityTypesProvider('c1').overrideWith((ref) async {
      if (typesError != null) throw typesError;
      return types ?? _types;
    }),
    activeMembersProvider('c1').overrideWith((ref) async {
      if (membersError != null) throw membersError;
      return members ?? _members;
    }),
    globalCausesProvider.overrideWith((ref) async {
      if (causesError != null) throw causesError;
      // Passa pelo domínio, como o repositório de verdade faz — é o que o teste
      // do dropdown mais abaixo verifica.
      return GlobalCause.sortedByName(_causes);
    }),
    activityByIdProvider('a1').overrideWith((ref) async {
      if (activityError != null) throw activityError;
      return _activity;
    }),
    activityAttendanceProvider('a1').overrideWith((ref) async => present),
    yearStatusProvider('c1', const LionsYear(2026)).overrideWith(
      (ref) async => yearStatus ?? YearStatus.open(const LionsYear(2026)),
    ),
    yearStatusProvider('c1', const LionsYear(2025)).overrideWith(
      (ref) async => yearStatus ?? YearStatus.open(const LionsYear(2025)),
    ),
    activityRepositoryProvider.overrideWithValue(repository),
    // O usecase real: é a composição dele que se quer exercitar, da tela até o
    // repositório.
    saveActivityProvider.overrideWithValue(SaveActivity(repository)),
  ],
);

String _textOf(WidgetTester tester, Key key) => tester.widget<TextFormField>(find.byKey(key)).controller!.text;

/// Os pontos exibidos. Não há controller para ler: o campo é só leitura, porque
/// quem define o valor é o tipo de participação.
String _pointsShown(WidgetTester tester) {
  final field = tester.widget<InputDecorator>(find.byKey(ActivityFormKeys.pointsField));
  return ((field.child! as Padding).child! as Text).data!;
}

/// Toca garantindo que o alvo esteja visível.
///
/// **A tela inteira rola**, e é isso que o formulário unificado tem de diferente
/// das três telas que ele substituiu: com seis campos e uma lista de associados,
/// o botão de salvar e os últimos participantes ficam abaixo da dobra em 360 px.
/// Um `tap` sem rolar até lá acerta o vazio e o teste falha com "0 widgets".
Future<void> _tap(WidgetTester tester, Finder alvo) async {
  // Zero candidatos: o alvo está fora da tela **e** já foi descartado pelo
  // `ListView` — o que acontece ao subir depois de ter rolado até o fim. Rolar de
  // volta o reconstrói.
  if (alvo.evaluate().isEmpty) {
    // `scrollable:` explícito: há mais de um `Scrollable` na árvore, e sem dizer
    // qual o `scrollUntilVisible` falha com "Too many elements".
    await tester.scrollUntilVisible(
      alvo,
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }
  // `ensureVisible` exige um único candidato, e item de dropdown aberto aparece
  // duas vezes (o do menu e o do campo). Nesses casos o alvo está em overlay, por
  // definição visível — rolar até ele não faz sentido.
  if (alvo.evaluate().length == 1) {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
  }
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

/// Rola até o campo, quando o `ListView` já o descartou por estar fora da tela.
Future<void> _scrollTo(WidgetTester tester, Key key) async {
  // Arrasta para baixo (o conteúdo sobe) em passos, e não `scrollUntilVisible`:
  // este último precisa que o alvo **exista** para medi-lo, e o que se procura
  // aqui é justamente um campo que o `ListView` já descartou.
  for (var i = 0; i < 10 && find.byKey(key).evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
  }
}

/// Digita garantindo que o campo esteja visível.
Future<void> _type(WidgetTester tester, Key key, String texto) async {
  if (find.byKey(key).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.byKey(key),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(key), texto);
  await tester.pumpAndSettle();
}

/// Preenche o nome de uma participação nova.
///
/// O formulário **não** semeia mais o nome com o nome do tipo: em branco, ele
/// pede o que só o secretário sabe — qual reunião é esta. Todo teste que envia
/// um lançamento novo passa por aqui, porque sem nome o `validator` barra o
/// envio antes de o repositório ser chamado.
Future<void> _typeName(WidgetTester tester, [String nome = 'Reunião de setembro']) =>
    _type(tester, ActivityFormKeys.nameField, nome);

void main() {
  group('a semente', () {
    testWidgets('participação nova parte do primeiro tipo, com o nome em branco', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.newActivity), findsOneWidget);
      expect(find.text('Reunião ordinária'), findsWidgets);
      expect(_pointsShown(tester), '10');
      // **O nome não é semeado.** Vinha preenchido com o nome do tipo, e o
      // secretário salvava sem tocar nele — a lista virava dez linhas
      // 'Reunião ordinária' indistinguíveis. Em branco, o campo pede o que só
      // ele sabe: qual reunião é esta.
      expect(_textOf(tester, ActivityFormKeys.nameField), '');
    });

    testWidgets('trocar o tipo não escreve no nome já digitado', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _typeName(tester, 'Reunião de novembro');
      await _tap(tester, find.byKey(ActivityFormKeys.typeField));
      await _tap(tester, find.text('Evento').last);

      // Os pontos acompanham o tipo novo; o nome, não.
      expect(_pointsShown(tester), '20');
      await _scrollTo(tester, ActivityFormKeys.nameField);
      expect(_textOf(tester, ActivityFormKeys.nameField), 'Reunião de novembro');
    });

    testWidgets('editar copia tudo da semente, inclusive observação e causa', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.edit), findsOneWidget);
      expect(_textOf(tester, ActivityFormKeys.nameField), 'Feirão da Cidadania');
      expect(_pointsShown(tester), '25');
      expect(_textOf(tester, ActivityFormKeys.noteField), 'na praça central');
      expect(find.text('20/05/2026'), findsOneWidget);
      // A causa escolhida aparece selecionada no dropdown.
      expect(find.text('Juventude'), findsWidgets);
    });

    testWidgets('editar semeia a marcação de presença que já existe', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository(), present: const {'m1', 'm3'}),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.participantsCounter(2, 3)), findsOneWidget);
      expect(
        tester.widget<AppSelectableTile>(find.byKey(ActivityFormKeys.participantTile('m1'))).selected,
        isTrue,
      );
      expect(
        tester.widget<AppSelectableTile>(find.byKey(ActivityFormKeys.participantTile('m2'))).selected,
        isFalse,
      );
    });

    testWidgets('participação nova começa sem ninguém marcado', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.participantsCounter(0, 3)), findsOneWidget);
    });
  });

  group('a descrição do tipo', () {
    testWidgets('aparece abaixo do dropdown quando o tipo tem uma', (tester) async {
      // É o único momento em que a descrição é lida **enquanto** uma decisão está
      // sendo tomada: ela responde "escolhi o tipo certo?" antes de gravar.
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityFormKeys.typeDescription), findsOneWidget);
      expect(find.text('Reunião regular do clube.'), findsOneWidget);
    });

    testWidgets('some — sem deixar espaço vazio — quando o tipo não tem descrição', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository(), types: const [_semDescricao]),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityFormKeys.typeDescription), findsNothing);
    });

    testWidgets('troca junto com o tipo escolhido', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.typeField));
      await _tap(tester, find.text('Evento').last);

      expect(find.byKey(ActivityFormKeys.typeDescription), findsNothing);
    });
  });

  group('os pontos', () {
    testWidgets('trocar de tipo passa a mostrar o valor do tipo escolhido', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.typeField));
      await _tap(tester, find.text('Evento').last);

      expect(_pointsShown(tester), '20');
    });

    testWidgets('não são digitáveis: o campo é só leitura', (tester) async {
      // Quem define o valor é o tipo de participação. Não há campo de texto na
      // tela para os pontos — nem editável nem desabilitado.
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityFormKeys.pointsField), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ActivityFormKeys.pointsField),
          matching: find.byType(EditableText),
        ),
        findsNothing,
      );
      expect(find.text(S.activityPointsFromType), findsOneWidget);
    });

    testWidgets('editar sem trocar o tipo mantém o valor já lançado', (tester) async {
      // A participação vale 25, e o tipo dela vale 20 hoje: alterar o padrão do
      // tipo **não** reescreve o passado.
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(_pointsShown(tester), '25');
    });

    testWidgets('editar trocando o tipo passa a valer o do tipo novo', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.typeField));
      await _tap(tester, find.text('Reunião ordinária').last);

      expect(_pointsShown(tester), '10');
    });

    testWidgets('o valor salvo é o do tipo, não um digitado', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.lastArgs?.points, 10);
    });

    testWidgets('nome em branco não passa da validação', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _type(tester, ActivityFormKeys.nameField, '');
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(find.text(S.requiredField), findsWidgets);
      expect(repository.createCount, 0);
    });
  });

  group('os participantes', () {
    testWidgets('marcar um associado atualiza o contador', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.participantTile('m2')));

      expect(find.text(S.participantsCounter(1, 3)), findsOneWidget);
    });

    testWidgets('marcar todos marca a sala inteira', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.markAllButton));

      expect(find.text(S.participantsCounter(3, 3)), findsOneWidget);
    });

    testWidgets('desmarcar limpa a marcação', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository(), present: const {'m1', 'm2', 'm3'}),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.unmarkAllButton));

      expect(find.text(S.participantsCounter(0, 3)), findsOneWidget);
    });

    testWidgets('tocar de novo desmarca quem estava marcado', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.participantTile('m1')));

      expect(find.text(S.participantsCounter(0, 3)), findsOneWidget);
    });

    testWidgets('clube sem associado avisa e mantém o envio habilitado', (tester) async {
      // O caso do primeiro dia. Bloquear aqui obrigaria a cadastrar cinquenta
      // associados antes de registrar a primeira reunião.
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(repository, members: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.noMembersToMark), findsOneWidget);
      expect(find.byKey(ActivityFormKeys.participantsList), findsNothing);
      expect(find.byKey(ActivityFormKeys.markAllButton), findsNothing);

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.createCount, 1);
    });
  });

  group('o envio', () {
    testWidgets('cria a participação e grava os participantes num toque', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');
      await _tap(tester, find.byKey(ActivityFormKeys.markAllButton));
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.createCount, 1);
      expect(repository.lastArgs?.name, 'Reunião de setembro');
      expect(repository.attendanceCount, 1);
      expect(repository.lastParticipants, {'m1', 'm2', 'm3'});
    });

    testWidgets('editar altera, e não cria outra participação', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(repository),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.updateCount, 1);
      expect(repository.createCount, 0);
    });

    testWidgets('o campo de observação avisa que ela é pública', (tester) async {
      // O rótulo "O que aconteceu?" soa como registro interno, e o texto vai para
      // o extrato público do associado — alcançado pelo link do WhatsApp, sem
      // login. Sem o aviso, o secretário descobre a exposição quando alguém lê.
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.activityNoteHint), findsOneWidget);
    });

    testWidgets('a observação preenchida vai no envio', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _type(tester, ActivityFormKeys.noteField, 'na praça central');
      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.lastArgs?.note, 'na praça central');
    });

    testWidgets('a observação em branco vai como nula', (tester) async {
      // Em teste separado, e não como segunda metade do de cima: montar duas
      // telas no mesmo `testWidgets` deixa o descarte do primeiro container com
      // timer pendente, e o teste falha por isso em vez de pela afirmação.
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.lastArgs?.note, isNull);
    });

    testWidgets('a causa global é opcional: sem escolher, vai nula', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.lastArgs?.causeId, isNull);
    });

    testWidgets('escolher a causa a envia', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.causeField));
      await _tap(tester, find.text('Fome').last);
      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.lastArgs?.causeId, 'causa-4');
    });

    testWidgets('as causas aparecem em ordem alfabética no dropdown', (tester) async {
      // A lista chega fora de ordem (`_causes`). Numa lista de oito nomes, fora
      // de ordem obriga o secretário a ler todos para achar o que procura.
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.causeField));

      // `toSet()` preservando a ordem de inserção: com o dropdown aberto, a opção
      // **selecionada** é renderizada duas vezes — uma no campo, uma na lista —, e
      // a duplicata atrapalharia a comparação sem dizer nada sobre a ordem.
      final nomes = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(DropdownMenuItem<String?>),
              matching: find.byType(Text),
            ),
          )
          .map((t) => t.data)
          .whereType<String>()
          .toSet()
          .toList();

      // "Nenhuma" primeiro — é o padrão, e não entra na ordenação —, e as causas
      // em ordem depois.
      expect(nomes.first, S.globalCauseNone);
      expect(nomes.sublist(1), [
        'Câncer Infantil',
        'Fome',
        'Juventude',
        'Visão',
      ]);
    });

    testWidgets('"Nenhuma" é uma opção do dropdown de causa', (tester) async {
      // Obrigar a escolher faria o secretário marcar a primeira da lista só para
      // poder salvar — pior que campo vazio, porque parece dado.
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository()),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.causeField));

      expect(find.text(S.globalCauseNone), findsWidgets);
    });

    testWidgets('duplo toque não envia duas vezes', (tester) async {
      final repository = _SpyActivityRepository(gated: true);
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _typeName(tester);
      await tester.tap(find.byKey(ActivityFormKeys.saveButton));
      await tester.pump();
      await tester.tap(find.byKey(ActivityFormKeys.saveButton));
      await tester.pump();

      expect(repository.createCount, 1);

      repository.responder();
      await tester.pumpAndSettle();
    });

    testWidgets('erro do envio aparece acima do botão e o formulário fica intacto', (tester) async {
      // Requisito explícito do clube: o secretário está de pé, na frente de
      // todos, e a marcação não pode ser perdida.
      final repository = _SpyActivityRepository(failure: const NetworkFailure());
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _type(tester, ActivityFormKeys.nameField, 'Reunião de setembro');
      await _tap(tester, find.byKey(ActivityFormKeys.markAllButton));
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
      // O que foi digitado e marcado continua na tela. O contador primeiro: ele
      // está no fim do formulário, onde o toque em salvar deixou a rolagem — e
      // subir até o campo de nome faz o `ListView` descartá-lo.
      expect(find.text(S.participantsCounter(3, 3)), findsOneWidget);
      await _scrollTo(tester, ActivityFormKeys.nameField);
      expect(_textOf(tester, ActivityFormKeys.nameField), 'Reunião de setembro');
    });

    testWidgets('falha só na presença aparece, e o formulário fica intacto', (tester) async {
      final repository = _SpyActivityRepository(attendanceFailure: const NetworkFailure());
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(ActivityFormKeys.markAllButton));
      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
      expect(find.text(S.participantsCounter(3, 3)), findsOneWidget);
    });

    testWidgets('ValidationFailure do repositório aparece ao lado do botão', (tester) async {
      final repository = _SpyActivityRepository(
        failure: const ValidationFailure('Confira os dados informados.', field: 'name'),
      );
      await pumpApp(tester, const ActivityFormPage(), container: _container(repository));
      await tester.pumpAndSettle();

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(find.text('Confira os dados informados.'), findsOneWidget);
    });

    testWidgets('ano encerrado desabilita o envio antes do toque', (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(
          repository,
          yearStatus: YearStatus(
            year: const LionsYear(2026),
            closedAt: DateTime(2027, 6, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // O motivo é visível **antes** do toque: o secretário não preenche seis
      // campos para só então descobrir que o ano fechou.
      expect(find.textContaining('foi encerrado'), findsOneWidget);

      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.createCount, 0);
    });
  });

  group('falhas de carregamento', () {
    testWidgets('falha ao carregar o clube oferece tentar de novo', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository(), clubError: const NetworkFailure()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha ao carregar os tipos oferece tentar de novo', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository(), typesError: const NetworkFailure()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha ao carregar os associados oferece tentar de novo', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(_SpyActivityRepository(), membersError: const NetworkFailure()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha ao carregar a participação editada oferece tentar de novo', (tester) async {
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(
          _SpyActivityRepository(),
          activityError: const NotFound('esta participação'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('falha nas causas não derruba a tela', (tester) async {
      // O campo é opcional. Trocar a tela inteira por um esqueleto porque oito
      // nomes fixos não chegaram é gastar a tela com o campo menos importante
      // dela — e impediria de lançar a participação por causa de nada.
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivityFormPage(),
        container: _container(repository, causesError: const NetworkFailure()),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ActivityFormKeys.nameField), findsOneWidget);
      expect(find.byKey(ActivityFormKeys.causeField), findsOneWidget);

      await _typeName(tester);
      await _tap(tester, find.byKey(ActivityFormKeys.saveButton));

      expect(repository.createCount, 1);
    });
  });
}
