import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uma requisição capturada, para conferir o que o datasource pediu ao banco.
class _Call {
  _Call(this.method, this.uri, this.body, this.headers);

  final String method;
  final Uri uri;
  final Object? body;
  final Map<String, String> headers;

  /// Colunas pedidas no `select`.
  String get select => uri.queryParameters['select'] ?? '';
}

/// Servidor de mentira no lugar do PostgREST.
///
/// Testa o que os testes de modelo não alcançam: **a consulta em si** — quais
/// colunas o datasource pede, quais filtros aplica e o que envia na escrita.
/// Nome de coluna errado só aparece aqui ou contra o banco real.
class _FakeSupabase {
  _FakeSupabase({
    this.rows = const [],
    this.status = 200,
    this.error,
    this.returnsObject = false,
  });

  final List<Map<String, dynamic>> rows;
  final int status;
  final Map<String, dynamic>? error;

  /// Funções que devolvem um tipo de linha (`returns club`) respondem com um
  /// objeto, não com uma lista.
  final bool returnsObject;

  final List<_Call> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add(
        _Call(
          request.method,
          request.url,
          request.body.isEmpty ? null : jsonDecode(request.body),
          request.headers,
        ),
      );

      if (error != null) {
        return http.Response(
          jsonEncode(error),
          status,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }

      // `.single()` pede objeto, não lista — o cabeçalho diz qual. Funções
      // que devolvem um tipo de linha também respondem com objeto.
      final wantsObject = returnsObject || (request.headers['Accept']?.contains('vnd.pgrst.object') ?? false);

      return http.Response(
        jsonEncode(wantsObject ? (rows.isEmpty ? null : rows.first) : rows),
        status,
        headers: {'content-type': 'application/json'},
        // O SDK lê `response.request` ao interpretar o corpo; sem isto,
        // qualquer resposta quebra antes de chegar ao datasource.
        request: request,
      );
    }),
  );

  _Call get lastCall => calls.last;
}

void main() {
  group('associados', () {
    test('a consulta pede as colunas do esquema e filtra pelo clube', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'm1',
            'club_id': 'c1',
            'first_name': 'Maria',
            'last_name': 'Silva',
            'active': true,
          },
        ],
      );

      final members = await MemberRemoteDataSource(fake.client).list('c1');

      expect(members.single.toEntity().fullName, 'Maria Silva');
      expect(fake.lastCall.select, contains('first_name'));
      expect(fake.lastCall.select, contains('club_id'));
      expect(fake.lastCall.uri.query, contains('club_id=eq.c1'));
      // Ordem alfabética já vem do banco.
      expect(fake.lastCall.uri.query, contains('order='));
    });

    test('a colagem em lote não deixa nome repetido derrubar tudo', () async {
      final fake = _FakeSupabase(rows: const []);

      await MemberRemoteDataSource(fake.client).addMany(
        clubId: 'c1',
        names: [
          (firstName: 'Ana', lastName: 'Costa'),
          (firstName: 'Carlos', lastName: 'Souza'),
        ],
      );

      final body = fake.lastCall.body! as List<dynamic>;
      expect(body.length, 2);
      expect((body.first as Map)['first_name'], 'Ana');
      // `ignoreDuplicates` vira `resolution=ignore-duplicates` no cabeçalho da
      // requisição; aqui basta garantir que é um upsert por conflito de nome.
      expect(fake.lastCall.uri.query, contains('on_conflict='));
    });

    test('marcar fora da disputa altera o estado, nunca exclui', () async {
      final fake = _FakeSupabase(rows: const []);

      await MemberRemoteDataSource(
        fake.client,
      ).setActive(memberId: 'm1', active: false);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.body, {'active': false});
    });
  });

  group('atividades', () {
    test('a consulta traz o nome do tipo e a contagem de presentes', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Reunião',
            'date': '2026-08-05',
            'points': 10,
            'canceled_at': null,
            'activity_type': {'name': 'Reunião ordinária'},
            'attendance': [
              {'count': 38},
            ],
          },
        ],
      );

      final activities = await ActivityRemoteDataSource(
        fake.client,
      ).listByYear('c1', 2026);

      expect(activities.single.toEntity().attendanceCount, 38);
      expect(fake.lastCall.select, contains('activity_type:activity_type_id'));
      expect(fake.lastCall.select, contains('attendance(count)'));
      // O ano é filtrado pela coluna derivada, não por intervalo de datas.
      expect(fake.lastCall.uri.query, contains('lions_year=eq.2026'));
    });

    test('a data é enviada sem hora, para o fuso não mover o dia', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Reunião',
            'date': '2026-08-05',
            'points': 10,
            'canceled_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).create(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Reunião',
        // Lançada às 23h: com ISO completo, o fuso jogaria para o dia
        // seguinte.
        date: DateTime(2026, 8, 5, 23, 30),
        points: 10,
      );

      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['date'], '2026-08-05');
    });

    test('cancelar marca a data, sem apagar a atividade', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).cancel('a1');

      expect(fake.lastCall.method, 'PATCH');
      expect((fake.lastCall.body! as Map)['canceled_at'], isNotNull);
    });

    // REQ-082: the list of types brings the flag Conta na sequência
    test('listTypes asks for counts_for_streak', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).listTypes('c1', onlyOffered: false);

      expect(fake.lastCall.select, contains('counts_for_streak'));
    });

    // REQ-082: the board marks 'Campanha comunitária': only the flag of that type is written
    test('setTypeCountsForStreak patches only counts_for_streak of the type', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).setTypeCountsForStreak(id: 't3', value: true);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.uri.path, endsWith('/activity_type'));
      expect(fake.lastCall.uri.queryParameters['id'], 'eq.t3');
      expect(fake.lastCall.body, {'counts_for_streak': true});
    });

    // REQ-082: the board unmarks 'Reunião ordinária'
    test('setTypeCountsForStreak sends false when unmarking', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).setTypeCountsForStreak(id: 't1', value: false);

      expect(fake.lastCall.body, {'counts_for_streak': false});
    });

    test('o tipo arquivado sai pela data, não por exclusão', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).archiveType('t1');

      expect(fake.lastCall.method, 'PATCH');
      expect((fake.lastCall.body! as Map).containsKey('archived_at'), isTrue);
    });

    test('salvar presença remove os desmarcados e insere os novos', () async {
      // Não apaga tudo para reinserir: isso trocaria autor e data de
      // lançamentos que não mudaram, e o histórico precisa distinguir o
      // registro original da correção.
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm1',
            'status': 'approved',
            'day': '2026-08-05',
            'activity': {'date': '2026-08-05'},
          },
          {
            'member_id': 'm2',
            'status': 'approved',
            'day': '2026-08-05',
            'activity': {'date': '2026-08-05'},
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).saveAttendance(
        clubId: 'c1',
        activityId: 'a1',
        presentMemberIds: {'m2', 'm3'},
      );

      final methods = fake.calls.map((call) => call.method).toList();
      expect(methods, containsAll(<String>['GET', 'DELETE', 'POST']));

      final delete = fake.calls.firstWhere((call) => call.method == 'DELETE');
      expect(delete.uri.query, contains('m1'));
      expect(delete.uri.query, isNot(contains('m2')));

      final insert = fake.calls.firstWhere((call) => call.method == 'POST');
      final inserted = insert.body! as List<dynamic>;
      expect(inserted.length, 1);
      expect((inserted.first as Map)['member_id'], 'm3');
    });

    // REQ-042: on 20/10 the board registers João at the 05/08 meeting worth 10 points: 1 approved attendance, 10 points
    // in the ranking
    test('should not send status when the board registers attendance', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(
        fake.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'m1'});

      final insert = fake.calls.firstWhere((call) => call.method == 'POST');
      final inserted = (insert.body! as List<dynamic>).cast<Map<String, dynamic>>();
      expect(inserted, hasLength(1));
      expect(inserted.single.keys, isNot(contains('status')));
      expect(inserted.single['member_id'], 'm1');
    });

    // REQ-042: Antônio, without a phone, registered by the board at the 05/08 meeting: 1 approved attendance
    // REQ-060 C5: Antônio, without a phone, registered by the board on 06/08 at the 05/08 meeting: 1 approved attendance
    test('should insert one attendance without status when the board adds a member without access', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'joao',
            'status': 'approved',
            'day': '2026-08-05',
            'activity': {'date': '2026-08-05'},
          },
        ],
      );

      await ActivityRemoteDataSource(
        fake.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'joao', 'antonio'});

      final insert = fake.calls.firstWhere((call) => call.method == 'POST');
      final inserted = (insert.body! as List<dynamic>).cast<Map<String, dynamic>>();
      expect(inserted, hasLength(1));
      expect(inserted.single.keys, isNot(contains('status')));
      expect(inserted.single['member_id'], 'antonio');
    });

    test('sem mudança nenhuma, nada é escrito', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm1',
            'status': 'approved',
            'day': '2026-08-05',
            'activity': {'date': '2026-08-05'},
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).saveAttendance(
        clubId: 'c1',
        activityId: 'a1',
        presentMemberIds: {'m1'},
      );

      expect(fake.calls.map((call) => call.method), ['GET']);
    });

    // REQ-021: the board list of a multi-day activity reads only the start date
    test('ler a presença olha só o dia de início do evento', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm1',
            'status': 'approved',
            'day': '2026-12-20',
            'activity': {'date': '2026-12-20'},
          },
          {
            'member_id': 'm2',
            'status': 'approved',
            'day': '2026-12-21',
            'activity': {'date': '2026-12-20'},
          },
          {'member_id': 'm3', 'status': 'approved', 'day': '2026-12-20'},
        ],
      );

      final present = await ActivityRemoteDataSource(fake.client).attendanceOf('a1');

      expect(present, {'m1'});
      expect(fake.lastCall.select, contains('day'));
      expect(fake.lastCall.select, contains('activity:activity_id(date)'));
      expect(fake.lastCall.uri.query, contains('activity_id=eq.a1'));
    });

    // REQ-021: unmarking on the board list never removes the attendance of another day
    test('desmarcar apaga só a presença do dia de início', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm1',
            'status': 'approved',
            'day': '2026-12-20',
            'activity': {'date': '2026-12-20'},
          },
          {
            'member_id': 'm2',
            'status': 'approved',
            'day': '2026-12-21',
            'activity': {'date': '2026-12-20'},
          },
        ],
      );

      await ActivityRemoteDataSource(
        fake.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {});

      final delete = fake.calls.singleWhere((call) => call.method == 'DELETE');
      expect(delete.uri.queryParameters['day'], 'eq.2026-12-20');
      expect(delete.uri.queryParameters['activity_id'], 'eq.a1');
      expect(delete.uri.queryParameters['member_id'], contains('m1'));
      expect(delete.uri.queryParameters['member_id'], isNot(contains('m2')));
    });

    // REQ-021: an attendance on another day does not count as present on the start date
    test('quem só tem presença em outro dia ganha a do dia de início', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm2',
            'status': 'approved',
            'day': '2026-12-21',
            'activity': {'date': '2026-12-20'},
          },
        ],
      );

      await ActivityRemoteDataSource(
        fake.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'m2'});

      final insert = fake.calls.singleWhere((call) => call.method == 'POST');
      final inserted = (insert.body! as List<dynamic>).single as Map<String, dynamic>;
      expect(inserted['member_id'], 'm2');
      expect(inserted.containsKey('day'), isFalse);
      expect(inserted.containsKey('status'), isFalse);
      expect(fake.calls.where((call) => call.method == 'DELETE'), isEmpty);
    });

    // REQ-044: the attendance list of the 05/08 meeting shows "João Silva — pendente": the pending one is not a checkbox
    // already marked
    test('should read only approved attendances for the board list', () async {
      Map<String, dynamic> row(String memberId, String status) => {
        'member_id': memberId,
        'status': status,
        'day': '2026-08-05',
        'activity': {'date': '2026-08-05'},
      };
      final fake = _FakeSupabase(rows: [row('maria', 'approved'), row('joao', 'pending'), row('ana', 'rejected')]);

      final present = await ActivityRemoteDataSource(fake.client).attendanceOf('a1');

      expect(present, {'maria'});
      expect(fake.lastCall.select, contains('status'));
    });

    // REQ-044: saving the 05/08 meeting never deletes nor duplicates the attendance João marked as "pendente"
    test('should neither delete nor insert over a non approved attendance', () async {
      const rows = [
        {
          'member_id': 'joao',
          'status': 'pending',
          'day': '2026-08-05',
          'activity': {'date': '2026-08-05'},
        },
      ];
      final absent = _FakeSupabase(rows: rows);
      final present = _FakeSupabase(rows: rows);

      await ActivityRemoteDataSource(
        absent.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {});
      await ActivityRemoteDataSource(
        present.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'joao'});

      expect(absent.calls.map((call) => call.method), ['GET']);
      expect(present.calls.map((call) => call.method), ['GET']);
    });

    // REQ-045: João marks his attendance of 05/08 between the board's reading and saving: 1 attendance of João on 05/08
    test('should ignore a duplicate attendance when the board saves', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(
        fake.client,
      ).saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'joao'});

      final insert = fake.calls.singleWhere((call) => call.method == 'POST');
      expect(insert.uri.queryParameters['on_conflict'], 'activity_id,member_id,day');
      expect(insert.headers['Prefer'], contains('resolution=ignore-duplicates'));
      final inserted = (insert.body! as List<dynamic>).single as Map<String, dynamic>;
      expect(inserted['member_id'], 'joao');
      expect(inserted.containsKey('status'), isFalse);
      expect(inserted.containsKey('day'), isFalse);
    });

    test('o tipo de atividade só oferece o que não foi arquivado', () async {
      // Arquivar não exclui: atividade antiga mantém o tipo que tinha. O filtro
      // é o que impede o tipo arquivado de reaparecer em cadastro novo.
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(
        fake.client,
      ).listTypes('c1', onlyOffered: true);

      expect(fake.lastCall.uri.query, contains('archived_at=is.null'));
      expect(fake.lastCall.uri.query, contains('order=name'));
    });

    test('a conferência de tipos inclui os arquivados', () async {
      // A tela de tipos mostra o arquivado, com a marcação — é de lá que se
      // confere o histórico. Aqui o filtro **não** pode entrar.
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(
        fake.client,
      ).listTypes('c1', onlyOffered: false);

      // `archived_at` continua no `select` — é a coluna que a tela usa para
      // marcar o arquivado. O que não pode existir é o **filtro**.
      expect(fake.lastCall.uri.query, isNot(contains('archived_at=is.null')));
    });

    test('criar tipo envia o valor padrão e devolve o tipo pronto', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 't9',
            'club_id': 'c1',
            'name': 'Mutirão',
            'default_points': 15,
            'archived_at': null,
          },
        ],
      );

      final type = await ActivityRemoteDataSource(
        fake.client,
      ).createType(clubId: 'c1', name: 'Mutirão', defaultPoints: 15);

      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['club_id'], 'c1');
      expect(body['default_points'], 15);
      expect(type.toEntity().defaultPoints, 15);
    });

    test('alterar o valor do tipo não toca no que já foi lançado', () async {
      // A escrita é só na linha do tipo. O ponto da atividade foi copiado no
      // lançamento, e nenhum `update` daqui o alcança — se esta escrita
      // passasse a mexer em `activity`, o ranking de anos passados mudaria.
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 't1',
            'club_id': 'c1',
            'name': 'Reunião ordinária',
            'default_points': 12,
            'archived_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(
        fake.client,
      ).updateType(id: 't1', name: 'Reunião ordinária', defaultPoints: 12);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.uri.path, endsWith('/activity_type'));
      expect(fake.lastCall.uri.query, contains('id=eq.t1'));
      expect((fake.lastCall.body! as Map)['default_points'], 12);
    });

    test('a semente do formulário de edição vem pelo id', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Reunião',
            'date': '2026-08-05',
            'points': 10,
            'canceled_at': null,
            'activity_type': {'name': 'Reunião ordinária'},
          },
        ],
      );

      final activity = await ActivityRemoteDataSource(fake.client).byId('a1');

      expect(activity.toEntity().name, 'Reunião');
      expect(fake.lastCall.uri.query, contains('id=eq.a1'));
      // Pede as mesmas colunas da listagem: o formulário mostra o nome do tipo.
      expect(fake.lastCall.select, contains('activity_type:activity_type_id'));
    });

    test('editar a atividade também manda a data sem hora', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't2',
            'name': 'Campanha do agasalho',
            'date': '2026-08-05',
            'points': 15,
            'canceled_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).update(
        id: 'a1',
        activityTypeId: 't2',
        name: 'Campanha do agasalho',
        date: DateTime(2026, 8, 5, 23, 30),
        points: 15,
      );

      final body = fake.lastCall.body! as Map<String, dynamic>;
      // O mesmo cuidado do cadastro: com ISO completo, o fuso jogaria a
      // atividade lançada à noite para o dia seguinte — e o dia decide o ano
      // leonístico na virada de junho para julho.
      expect(body['date'], '2026-08-05');
      expect(body['activity_type_id'], 't2');
      expect(fake.lastCall.uri.query, contains('id=eq.a1'));
    });

    // REQ-051: listing the year requests the end date column
    test('should request end_date when listing the year', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).listByYear('c1', 2026);

      expect(fake.lastCall.select, contains('end_date'));
    });

    // REQ-051: loading one campaign from 20/12 to 22/12 reads its end date
    test('should read endDate when loading one activity', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Campanha',
            'date': '2026-12-20',
            'end_date': '2026-12-22',
            'points': 10,
            'canceled_at': null,
          },
        ],
      );

      final activity = await ActivityRemoteDataSource(fake.client).byId('a1');

      expect(activity.toEntity().endDate, DateTime(2026, 12, 22));
      expect(fake.lastCall.select, contains('end_date'));
    });

    // REQ-051: creating a campaign from 12/20 to 12/22 sends both dates
    test('should send end_date when creating an activity', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Campanha',
            'date': '2026-12-20',
            'end_date': '2026-12-22',
            'points': 10,
            'canceled_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).create(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Campanha',
        date: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22, 23, 30),
        points: 10,
      );

      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['date'], '2026-12-20');
      expect(body['end_date'], '2026-12-22');
    });

    // REQ-051: creating without an end date sends a single-day activity
    test('should send end_date equal to date when creating without end date', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Reunião',
            'date': '2026-08-05',
            'end_date': '2026-08-05',
            'points': 10,
            'canceled_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).create(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Reunião',
        date: DateTime(2026, 8, 5, 23, 30),
        points: 10,
      );

      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['date'], '2026-08-05');
      expect(body['end_date'], '2026-08-05');
    });

    // REQ-051: changing an activity always sends the end date, so the old one is never kept
    test('should always send end_date when updating an activity', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Campanha',
            'date': '2026-12-20',
            'end_date': '2026-12-22',
            'points': 10,
            'canceled_at': null,
          },
        ],
      );
      final dataSource = ActivityRemoteDataSource(fake.client);

      await dataSource.update(
        id: 'a1',
        activityTypeId: 't1',
        name: 'Campanha',
        date: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
        points: 10,
      );

      expect((fake.lastCall.body! as Map<String, dynamic>)['end_date'], '2026-12-22');

      await dataSource.update(
        id: 'a1',
        activityTypeId: 't1',
        name: 'Campanha',
        date: DateTime(2026, 12, 20),
        points: 10,
      );

      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['date'], '2026-12-20');
      expect(body['end_date'], '2026-12-20');
    });
  });

  group('presentes por atividade (planilha)', () {
    /// Duas atividades, uma delas de outro ano, e uma presença de associado
    /// apagado. É o formato que o PostgREST devolve com os dois `join`.
    List<Map<String, dynamic>> rows() => [
      {
        'activity_id': 'a1',
        'member': {'first_name': 'Zuleica', 'last_name': 'Andrade'},
        'activity': {'lions_year': 2026},
      },
      {
        'activity_id': 'a1',
        'member': {'first_name': 'Ana', 'last_name': 'Costa'},
        'activity': {'lions_year': 2026},
      },
      {
        'activity_id': 'a2',
        'member': {'first_name': 'Carlos', 'last_name': 'Souza'},
        // Ano anterior: não entra na planilha do ano pedido.
        'activity': {'lions_year': 2025},
      },
    ];

    test('agrupa por atividade, em ordem alfabética', () async {
      // Esta é a **única** leitura do aplicativo que não passa por repositório
      // — a exportação chama o datasource direto. Nenhum teste de repositório
      // a alcança, e a planilha é o que o clube usa na premiação.
      final fake = _FakeSupabase(rows: rows());

      final attendees = await ActivityRemoteDataSource(
        fake.client,
      ).attendeesByActivity('c1', 2026);

      expect(attendees, {
        'a1': ['Ana Costa', 'Zuleica Andrade'],
      });
      expect(fake.lastCall.select, contains('member:member_id'));
      expect(fake.lastCall.select, contains('activity:activity_id'));
      expect(fake.lastCall.uri.query, contains('club_id=eq.c1'));
    });

    /// Serves João's attendance on 08/05 with the given status, honoring the `status` filter as PostgREST does.
    SupabaseClient joaoAttendance(String status) => SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        final filter = request.url.queryParameters['status'];
        final matches = filter == null || filter == 'eq.$status';
        return http.Response(
          jsonEncode([
            if (matches)
              {
                'activity_id': 'a1',
                'member': {'first_name': 'João', 'last_name': 'Silva'},
                'activity': {'lions_year': 2026},
              },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    );

    // REQ-031: João's attendance on 08/05 is pending: he is not listed as present in the open year data
    test('should not list a pending attendance in the spreadsheet', () async {
      final attendees = await ActivityRemoteDataSource(joaoAttendance('pending')).attendeesByActivity('c1', 2026);

      expect(attendees, isEmpty);
    });

    // REQ-031: João's attendance on 08/05 is approved: he is listed as present in the open year data
    test('should list an approved attendance in the spreadsheet', () async {
      final attendees = await ActivityRemoteDataSource(joaoAttendance('approved')).attendeesByActivity('c1', 2026);

      expect(attendees, {
        'a1': ['João Silva'],
      });
    });

    // REQ-031: the year spreadsheet lists as present only members with an approved attendance
    test('should request only approved attendance for the spreadsheet', () async {
      final fake = _FakeSupabase(rows: rows());

      await ActivityRemoteDataSource(fake.client).attendeesByActivity('c1', 2026);

      expect(fake.lastCall.uri.query, contains('status=eq.approved'));
    });

    test('o ano é filtrado no aplicativo, não na consulta', () async {
      // Consequência a conhecer: a consulta traz **toda** a presença do clube e
      // o ano é separado aqui. Não é possível filtrar pela coluna da tabela
      // ligada num `select` do PostgREST. Para um clube com muitos anos, o
      // volume cresce — a planilha é a única tela que paga isso.
      final fake = _FakeSupabase(rows: rows());

      await ActivityRemoteDataSource(
        fake.client,
      ).attendeesByActivity('c1', 2026);

      // `lions_year` aparece no `select`, pela tabela ligada — o que não existe
      // é filtro por ele.
      expect(fake.lastCall.uri.query, isNot(contains('lions_year=eq')));
    });

    test(
      'linha sem atividade ou sem associado é ignorada, não derruba',
      () async {
        // Acontece quando o associado sai do clube e a linha ligada não vem. Um
        // `null` aqui viraria exceção no meio da exportação, e o secretário veria
        // "não foi possível gerar a planilha" sem nenhuma pista.
        final fake = _FakeSupabase(
          rows: const [
            {
              'activity_id': 'a1',
              'member': null,
              'activity': {'lions_year': 2026},
            },
            {
              'activity_id': 'a2',
              'member': {'first_name': 'Ana', 'last_name': 'Costa'},
              'activity': null,
            },
          ],
        );

        final attendees = await ActivityRemoteDataSource(
          fake.client,
        ).attendeesByActivity('c1', 2026);

        expect(attendees, isEmpty);
      },
    );
  });

  group('ranking', () {
    test('o ranking do clube sai por função, com clube e ano', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'member_id': 'm1',
            'full_name': 'Maria Silva',
            'points': 120,
            'participations': 12,
            'position': 1,
          },
        ],
      );

      final scores = await RankingRemoteDataSource(
        fake.client,
      ).scores('c1', 2026);

      expect(scores.single.toEntity().fullName, 'Maria Silva');
      expect(fake.lastCall.uri.path, endsWith('/rpc/club_ranking'));
      expect(fake.lastCall.body, {'p_club_id': 'c1', 'p_year': 2026});
    });

    test('a leitura pública exige o slug', () async {
      // É o que mantém o slug não-enumerável: sem ele, não há o que ler.
      final fake = _FakeSupabase(rows: const []);

      await RankingRemoteDataSource(
        fake.client,
      ).publicScores('modelo-7k2m', 2026);

      expect(fake.lastCall.uri.path, endsWith('/rpc/public_ranking'));
      expect((fake.lastCall.body! as Map)['p_slug'], 'modelo-7k2m');
    });

    test('a tabela de pontos do clube lê só o que ainda é oferecido', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'name': 'Campanha', 'description': 'Ação em prol da comunidade.', 'default_points': 15},
        ],
      );

      final rows = await RankingRemoteDataSource(fake.client).pointsTable('c1');

      // **Uma consulta, e não duas.** Havia uma segunda leitura em
      // `bonus_reason`; com o catálogo único ela deixou de existir, e com ela o
      // caminho em que uma das duas falhava e a tabela saía pela metade.
      expect(fake.calls.length, 1);
      expect(rows.length, 1);
      expect(rows.first.description, 'Ação em prol da comunidade.');
      expect(
        fake.calls.every((call) => call.uri.query.contains('archived_at=is')),
        isTrue,
      );
    });

    test('cabeçalho vazio do extrato público devolve nulo', () async {
      final fake = _FakeSupabase(rows: const []);

      final header = await RankingRemoteDataSource(fake.client).publicStatementHeader(
        slug: 'modelo-7k2m',
        year: 2026,
        memberId: 'm-dirigente',
      );

      expect(header, isNull);
    });
  });

  group('clube', () {
    test('o slug inexistente vira não encontrado', () async {
      final fake = _FakeSupabase(rows: const []);

      expect(
        () => ClubRemoteDataSource(fake.client).bySlug('nao-existe'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('o cadastro sai numa chamada só, à função transacional', () async {
      // Três escritas separadas deixariam um clube sem acesso se a segunda
      // falhasse — inalcançável e ocupando o CNPJ.
      final fake = _FakeSupabase(
        returnsObject: true,
        // A função devolve o clube **e** o convite do outro dirigente, emitido
        // na mesma transação — ver `0014_club_invite.sql`.
        rows: const [
          {
            'club': {
              'id': 'c1',
              'name': 'Lions Clube Modelo',
              'city': 'Cidade Exemplo',
              'state': 'RO',
              'division': 'A',
              'district': 'LD-4',
              'cnpj': '11222333000181',
              'address': 'Rua X',
              'president_name': 'Maria Silva',
              'president_whatsapp': '69999990001',
              'secretary_name': 'Carlos Souza',
              'secretary_whatsapp': '69999990002',
              'slug': 'lions-clube-modelo-7k2m',
              'blocked_at': null,
            },
            'partner_invite': {
              'code': 'LIONS-3F8PQR',
              'kind': 'partner',
              'role': 'secretary',
              'expires_at': '2026-08-07T00:00:00Z',
              'claimed_at': null,
            },
          },
        ],
      );

      final registro = await ClubRemoteDataSource(fake.client).register(
        club: ClubModel.fromJson(const {
          'id': '',
          'name': 'Lions Clube Modelo',
          'city': 'Cidade Exemplo',
          'state': 'RO',
          'division': 'A',
          'district': 'LD-4',
          'cnpj': '11222333000181',
          'address': 'Rua X',
          'president_name': 'Maria Silva',
          'president_whatsapp': '69999990001',
          'secretary_name': 'Carlos Souza',
          'secretary_whatsapp': '69999990002',
          'slug': 'lions-clube-modelo-7k2m',
          'blocked_at': null,
        }),
      );

      // O convite do outro cargo vem do banco: o código é gerado lá, e o
      // aplicativo não teria como conhecê-lo sem perguntar.
      expect(registro.partnerInvite.code, 'LIONS-3F8PQR');
      expect(registro.club.slug, 'lions-clube-modelo-7k2m');
      expect(fake.calls.length, 1);
      expect(fake.lastCall.uri.path, endsWith('/rpc/register_club'));

      // **Oito parâmetros, e nenhum de pessoa.** Quem é o fundador vem da
      // linha do convite que ele reivindicou; mandar daqui seria permitir
      // cadastrar um clube em nome de terceiros.
      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body.keys, hasLength(8));
      expect(body['p_slug'], 'lions-clube-modelo-7k2m');
      expect(body['p_cnpj'], '11222333000181');
      for (final proibido in [
        'p_president_name',
        'p_president_first_name',
        'p_secretary_name',
        'p_secretary_email',
        'p_secretary_password',
      ]) {
        expect(body.containsKey(proibido), isFalse, reason: proibido);
      }
    });

    test('a prévia do convite é uma função, chamável sem sessão', () async {
      final fake = _FakeSupabase(
        returnsObject: true,
        rows: const [
          {
            'status': 'valid',
            'kind': 'partner',
            'role': 'secretary',
            'club_name': 'Lions Clube Modelo',
            'club_id': 'c1',
          },
        ],
      );

      final preview = await ClubRemoteDataSource(
        fake.client,
      ).invitePreview('LIONS-7K2MPX');

      expect(fake.lastCall.uri.path, endsWith('/rpc/invite_preview'));
      expect(
        (fake.lastCall.body! as Map<String, dynamic>)['p_code'],
        'LIONS-7K2MPX',
      );
      expect(preview.toEntity().status, InviteStatus.valid);
      expect(preview.toEntity().clubName, 'Lions Clube Modelo');
    });

    test('o aceite manda o nome separado e o número só com dígitos', () async {
      final fake = _FakeSupabase(returnsObject: true, rows: const [{}]);

      await ClubRemoteDataSource(fake.client).acceptInvite(
        code: 'LIONS-7K2MPX',
        firstName: 'Carlos',
        lastName: 'Souza',
        whatsApp: '69999990002',
        role: 'secretary',
      );

      expect(fake.lastCall.uri.path, endsWith('/rpc/accept_invite'));
      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['p_first_name'], 'Carlos');
      expect(body['p_last_name'], 'Souza');
      expect(body['p_whatsapp'], '69999990002');
      expect(body['p_role'], 'secretary');
    });

    test('o clube da sessão é buscado pelo vínculo, nunca pelo slug', () async {
      final fake = _FakeSupabase(rows: const []);

      // Sem sessão não há vínculo: a consulta nem chega a ser montada.
      expect(
        () => ClubRemoteDataSource(fake.client).currentClub(),
        throwsA(isA<AuthenticationException>()),
      );
    });

    test('os anos com atividade saem por função', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'lions_year': 2026},
          {'lions_year': 2025},
        ],
      );

      final years = await ClubRemoteDataSource(
        fake.client,
      ).yearsWithActivity('c1');

      expect(years, [2026, 2025]);
      expect(fake.lastCall.uri.path, endsWith('/rpc/club_years'));
    });

    test('o estado do ano é lido por clube e ano', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'closed_at': '2027-06-30T23:59:00.000Z', 'reopened_at': null},
        ],
      );

      final status = await ClubRemoteDataSource(
        fake.client,
      ).yearStatus('c1', 2026);

      expect(status?.closedAt, isNotNull);
      expect(fake.lastCall.uri.query, contains('lions_year=eq.2026'));
    });
  });

  group('o catálogo único', () {
    test('a leitura de tipos traz a descrição', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).listTypes('c1', onlyOffered: true);

      expect(fake.lastCall.select, contains('description'));
    });

    test('criar tipo envia a descrição', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 't1',
            'club_id': 'c1',
            'name': 'Campanha',
            'description': 'Ação em prol da comunidade.',
            'default_points': 15,
            'archived_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).createType(
        clubId: 'c1',
        name: 'Campanha',
        description: 'Ação em prol da comunidade.',
        defaultPoints: 15,
      );

      expect((fake.lastCall.body! as Map)['description'], 'Ação em prol da comunidade.');
    });

    test('alterar tipo envia a descrição mesmo quando ela é nula', () async {
      // Chave ausente no mapa é "não mexa" para o PostgREST, não "apague":
      // apagar a descrição na tela não a apagaria no banco.
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 't1',
            'club_id': 'c1',
            'name': 'Campanha',
            'description': null,
            'default_points': 15,
            'archived_at': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).updateType(
        id: 't1',
        name: 'Campanha',
        defaultPoints: 15,
      );

      final body = fake.lastCall.body! as Map;
      expect(body.containsKey('description'), isTrue);
      expect(body['description'], isNull);
    });
  });

  group('a causa global na participação', () {
    test('a leitura de participações traz a observação e o nome da causa', () async {
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).listByYear('c1', 2026);

      expect(fake.lastCall.select, contains('note'));
      expect(fake.lastCall.select, contains('global_cause:global_cause_id(name)'));
    });

    test('criar participação envia observação e causa', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Campanha',
            'date': '2026-09-03',
            'points': 15,
            'canceled_at': null,
            'note': 'na praça central',
            'global_cause_id': 'causa-5',
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).create(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Campanha',
        date: DateTime(2026, 9, 3),
        points: 15,
        note: 'na praça central',
        globalCauseId: 'causa-5',
      );

      final body = fake.lastCall.body! as Map;
      expect(body['note'], 'na praça central');
      expect(body['global_cause_id'], 'causa-5');
      // A data vai sem hora: o ISO completo faria o fuso mover a data de uma
      // participação lançada à noite.
      expect(body['date'], '2026-09-03');
    });

    test('alterar participação envia as duas chaves mesmo nulas', () async {
      final fake = _FakeSupabase(
        rows: const [
          {
            'id': 'a1',
            'club_id': 'c1',
            'activity_type_id': 't1',
            'name': 'Campanha',
            'date': '2026-09-03',
            'points': 15,
            'canceled_at': null,
            'note': null,
            'global_cause_id': null,
          },
        ],
      );

      await ActivityRemoteDataSource(fake.client).update(
        id: 'a1',
        activityTypeId: 't1',
        name: 'Campanha',
        date: DateTime(2026, 9, 3),
        points: 15,
      );

      final body = fake.lastCall.body! as Map;
      expect(body.containsKey('note'), isTrue);
      expect(body.containsKey('global_cause_id'), isTrue);
    });

    test('as causas globais são lidas sem filtro de clube', () async {
      // A tabela é global. Um filtro por clube aqui não devolveria nada.
      final fake = _FakeSupabase(rows: const []);

      await ActivityRemoteDataSource(fake.client).listGlobalCauses();

      expect(fake.lastCall.uri.query, isNot(contains('club_id')));
      expect(fake.lastCall.uri.query, contains('archived_at=is.null'));
      expect(fake.lastCall.uri.query, contains('order=name'));
    });

    test('erro do banco chega tipado, e não cru', () async {
      final fake = _FakeSupabase(
        status: 400,
        error: const {
          'code': 'P0002',
          'message': 'O ano 2026 foi encerrado.',
          'details': null,
          'hint': null,
        },
      );

      expect(
        () => ActivityRemoteDataSource(fake.client).listByYear('c1', 2026),
        throwsA(isA<YearClosedException>()),
      );
    });

    test('o teto do gatilho chega como exceção própria', () async {
      // Sem esta tradução o gatilho seria inútil: `P0008` cairia na
      // classificação por texto e viraria "tente de novo".
      final fake = _FakeSupabase(
        status: 400,
        error: const {
          'code': 'P0008',
          'message': 'O clube já tem 20 tipos de participação.',
          'details': null,
          'hint': null,
        },
      );

      expect(
        () => ActivityRemoteDataSource(fake.client).createType(
          clubId: 'c1',
          name: 'O vigésimo primeiro',
          defaultPoints: 5,
        ),
        throwsA(isA<ActivityTypeLimitException>()),
      );
    });
  });
}
