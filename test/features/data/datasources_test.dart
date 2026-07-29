import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/bonus/data/bonus_data.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uma requisição capturada, para conferir o que o datasource pediu ao banco.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final Object? body;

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
      final wantsObject =
          returnsObject ||
          (request.headers['Accept']?.contains('vnd.pgrst.object') ?? false);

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
          {'member_id': 'm1'},
          {'member_id': 'm2'},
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

    test('sem mudança nenhuma, nada é escrito', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'member_id': 'm1'},
        ],
      );

      await ActivityRemoteDataSource(fake.client).saveAttendance(
        clubId: 'c1',
        activityId: 'a1',
        presentMemberIds: {'m1'},
      );

      expect(fake.calls.map((call) => call.method), ['GET']);
    });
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
      ).publicScores('lions-ji-parana-7k2m', 2026);

      expect(fake.lastCall.uri.path, endsWith('/rpc/public_ranking'));
      expect((fake.lastCall.body! as Map)['p_slug'], 'lions-ji-parana-7k2m');
    });

    test('a tabela de pontos do clube lê só o que ainda é oferecido', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'name': 'Campanha', 'default_points': 15},
        ],
      );

      final rows = await RankingRemoteDataSource(fake.client).pointsTable('c1');

      expect(rows.length, 2); // uma consulta de tipos, outra de motivos
      expect(
        fake.calls.every((call) => call.uri.query.contains('archived_at=is')),
        isTrue,
      );
    });

    test('cabeçalho vazio do extrato público devolve nulo', () async {
      final fake = _FakeSupabase(rows: const []);

      final header = await RankingRemoteDataSource(fake.client)
          .publicStatementHeader(
            slug: 'lions-ji-parana-7k2m',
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
        rows: const [
          {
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
        ],
      );

      await ClubRemoteDataSource(fake.client).register(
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
        presidentFirstName: 'Maria',
        presidentLastName: 'Silva',
        secretaryFirstName: 'Carlos',
        secretaryLastName: 'Souza',
        secretaryAuthUserId: 'u2',
      );

      expect(fake.calls.length, 1);
      expect(fake.lastCall.uri.path, endsWith('/rpc/register_club'));
      final body = fake.lastCall.body! as Map<String, dynamic>;
      expect(body['p_president_first_name'], 'Maria');
      expect(body['p_slug'], 'lions-clube-modelo-7k2m');
      // O secretário sai pronto do cadastro: sem isso, quem fosse dar acesso
      // a ele não o encontraria na lista de associados.
      expect(body['p_secretary_first_name'], 'Carlos');
      expect(body['p_secretary_auth_user_id'], 'u2');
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

  group('pontos avulsos', () {
    test('o valor é lido do motivo no momento do lançamento', () async {
      // Copiar o valor aqui é o que impede alterar o passado ao mudar o valor
      // padrão do motivo depois.
      final fake = _FakeSupabase(
        rows: const [
          {'default_points': 20},
        ],
      );

      await BonusRemoteDataSource(fake.client).createEntries(
        BonusEntryDraft(
          clubId: 'c1',
          bonusReasonId: 'r1',
          date: DateTime(2026, 9, 3),
          note: 'trouxe o João Pereira',
          memberIds: const ['m1', 'm2'],
        ),
      );

      final inserted = fake.lastCall.body! as List<dynamic>;
      expect(inserted.length, 2);
      expect((inserted.first as Map)['points'], 20);
      expect((inserted.first as Map)['note'], 'trouxe o João Pereira');
      expect((inserted.first as Map)['date'], '2026-09-03');
    });

    test('a conferência do ano traz motivo e associado', () async {
      final fake = _FakeSupabase(rows: const []);

      await BonusRemoteDataSource(fake.client).listEntries('c1', 2026);

      expect(fake.lastCall.select, contains('bonus_reason:bonus_reason_id'));
      expect(fake.lastCall.select, contains('member:member_id'));
      expect(fake.lastCall.uri.query, contains('lions_year=eq.2026'));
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
        () => BonusRemoteDataSource(fake.client).listEntries('c1', 2026),
        throwsA(isA<YearClosedException>()),
      );
    });
  });
}
