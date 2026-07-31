import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

/// Conversões de e para o banco.
///
/// **O gerador não protege contra nome de coluna errado** — ele gera a partir
/// da anotação que o desenvolvedor escreveu. Estes testes são o que substitui
/// essa falsa segurança: cada JSON aqui usa exatamente os nomes de coluna do
/// esquema em `supabase/migrations/`.
void main() {
  group('clube', () {
    // Espelha `select *` da tabela `club` (0001_schema.sql).
    final json = <String, dynamic>{
      'id': 'c1',
      'name': 'Lions Clube de Ji-Paraná',
      'city': 'Ji-Paraná',
      'state': 'RO',
      'division': 'A',
      'district': 'LD-4',
      'cnpj': '12345678000195',
      'address': 'Av. Marechal Rondon, 1000',
      'president_name': 'Maria Silva',
      'president_whatsapp': '69999990001',
      'secretary_name': 'Carlos Souza',
      'secretary_whatsapp': '69999990002',
      'slug': 'lions-ji-parana-7k2m',
      'blocked_at': null,
    };

    test('lê todas as colunas da tabela', () {
      final model = ClubModel.fromJson(json);

      expect(model.name, 'Lions Clube de Ji-Paraná');
      expect(model.presidentWhatsapp, '69999990001');
      expect(model.slug, 'lions-ji-parana-7k2m');
      expect(model.blockedAt, isNull);
    });

    test('vira entidade de domínio', () {
      final club = ClubModel.fromJson(json).toEntity();

      expect(club.presidentWhatsApp, '69999990001');
      expect(club.isBlocked, isFalse);
    });

    test('clube bloqueado traz a data', () {
      final model = ClubModel.fromJson({
        ...json,
        'blocked_at': '2026-08-01T10:00:00.000Z',
      });

      expect(model.toEntity().isBlocked, isTrue);
    });

    test('o corpo do insert não manda id nem bloqueio', () {
      const draft = ClubDraft(
        name: 'Lions Clube de Cacoal',
        city: 'Cacoal',
        state: 'RO',
        division: 'A',
        district: 'LD-4',
        cnpj: '98765432000110',
        address: 'Rua X',
      );

      final body = ClubModel.fromDraft(
        draft,
        'lions-cacoal-3p9x',
      ).toInsertJson();

      expect(body.containsKey('id'), isFalse);
      expect(body.containsKey('blocked_at'), isFalse);
      expect(body['slug'], 'lions-cacoal-3p9x');
      // **Os quatro campos de pessoa saem vazios**, e não é omissão: quem os
      // preenche é o banco, a partir da linha do convite. Mandar daqui um nome
      // digitado no formulário era o que permitia cadastrar clube em nome de
      // terceiros.
      expect(body['president_name'], '');
      expect(body['president_whatsapp'], '');
      expect(body['secretary_name'], '');
      expect(body['secretary_whatsapp'], '');
    });

    test('ida e volta preserva os campos', () {
      final model = ClubModel.fromJson(json);
      expect(ClubModel.fromJson(model.toJson()).toEntity(), model.toEntity());
    });
  });

  group('associado', () {
    final json = <String, dynamic>{
      'id': 'm1',
      'club_id': 'c1',
      'first_name': 'Maria',
      'last_name': 'Silva',
      'active': true,
    };

    test('lê as colunas da tabela member', () {
      final member = MemberModel.fromJson(json).toEntity();

      expect(member.fullName, 'Maria Silva');
      expect(member.active, isTrue);
    });

    test('quem saiu do clube chega com active falso', () {
      final member = MemberModel.fromJson({
        ...json,
        'active': false,
      }).toEntity();
      expect(member.isOutOfDispute, isTrue);
    });

    test('converte a entidade de volta para o formato do banco', () {
      const member = Member(
        id: 'm1',
        clubId: 'c1',
        firstName: 'Maria',
        lastName: 'Silva',
      );

      final body = MemberModel.fromEntity(member).toInsertJson();

      expect(body['first_name'], 'Maria');
      expect(body['club_id'], 'c1');
      expect(body.containsKey('id'), isFalse);
    });
  });

  group('tipo de atividade', () {
    test('lê as colunas e o arquivamento', () {
      final type = ActivityTypeModel.fromJson({
        'id': 't1',
        'club_id': 'c1',
        'name': 'Reunião ordinária',
        'default_points': 10,
        'archived_at': null,
      }).toEntity();

      expect(type.defaultPoints, 10);
      expect(type.isOffered, isTrue);

      final archived = ActivityTypeModel.fromJson({
        'id': 't2',
        'club_id': 'c1',
        'name': 'Evento antigo',
        'default_points': 20,
        'archived_at': '2026-09-01T10:00:00.000Z',
      }).toEntity();

      expect(archived.isOffered, isFalse);
    });
  });

  group('atividade', () {
    // Espelha o `select` de `activity_remote_data_source.dart`, com as
    // relações embutidas que o PostgREST devolve.
    final json = <String, dynamic>{
      'id': 'a1',
      'club_id': 'c1',
      'activity_type_id': 't1',
      'name': 'Reunião de agosto',
      'date': '2026-08-05',
      'points': 10,
      'canceled_at': null,
      'activity_type': {'name': 'Reunião ordinária'},
      'attendance': [
        {'count': 38},
      ],
    };

    test('lê as colunas, o nome do tipo e a contagem de presentes', () {
      final activity = ActivityModel.fromJson(json).toEntity();

      expect(activity.name, 'Reunião de agosto');
      expect(activity.typeName, 'Reunião ordinária');
      expect(activity.attendanceCount, 38);
      expect(activity.date, DateTime(2026, 8, 5));
      expect(activity.isCanceled, isFalse);
    });

    test('o ano leonístico sai da data lida do banco', () {
      final activity = ActivityModel.fromJson(json).toEntity();
      expect(activity.lionsYear.label, '2026-2027');
    });

    test('atividade sem presença lançada conta zero', () {
      final activity = ActivityModel.fromJson({
        ...json,
        'attendance': <Map<String, dynamic>>[],
      }).toEntity();

      expect(activity.attendanceCount, 0);
    });

    test('atividade cancelada traz a data do cancelamento', () {
      final activity = ActivityModel.fromJson({
        ...json,
        'canceled_at': '2026-08-20T12:00:00.000Z',
      }).toEntity();

      expect(activity.isCanceled, isTrue);
      expect(activity.canBeCanceled, isFalse);
    });
  });

  group('ranking', () {
    test('lê o retorno de club_ranking', () {
      // Colunas devolvidas pela função em 0004_ranking.sql.
      final score = MemberScoreModel.fromJson({
        'member_id': 'm1',
        'full_name': 'Maria Silva',
        'points': 120,
        'participations': 12,
        'rank_position': 1,
      });

      expect(score.toEntity().fullName, 'Maria Silva');
      expect(score.toEntity().points, 120);
      expect(score.position, 1);
    });

    test('a posição é opcional: a lista não a usa', () {
      final score = MemberScoreModel.fromJson({
        'member_id': 'm1',
        'full_name': 'Maria Silva',
        'points': 120,
        'participations': 12,
      });

      expect(score.position, isNull);
    });
  });

  group('extrato', () {
    test('lê a presença devolvida por member_statement', () {
      final entry = StatementEntryModel.fromJson({
        'entry_date': '2026-08-05',
        'kind': 'attendance',
        'label': 'Reunião ordinária',
        'note': null,
        'points': 10,
      }).toEntity();

      expect(entry.kind, ParticipationKind.attendance);
      expect(entry.note, isNull);
      expect(entry.date, DateTime(2026, 8, 5));
    });

    test('lê o lançamento avulso, com a observação', () {
      final entry = StatementEntryModel.fromJson({
        'entry_date': '2026-09-03',
        'kind': 'bonus',
        'label': 'Trazer associado novo',
        'note': 'trouxe o João Pereira',
        'points': 20,
      }).toEntity();

      expect(entry.kind, ParticipationKind.bonus);
      expect(entry.note, 'trouxe o João Pereira');
    });
  });

  group('tabela de pontos', () {
    test('distingue tipo de atividade de motivo avulso', () {
      final type = PointsTableRowModel.fromJson({
        'kind': 'activity_type',
        'name': 'Campanha',
        'points': 15,
      });
      final reason = PointsTableRowModel.fromJson({
        'kind': 'bonus_reason',
        'name': 'Doação',
        'points': 10,
      });

      expect(type.isActivityType, isTrue);
      expect(reason.isActivityType, isFalse);
      expect(type.toEntity().name, 'Campanha');
    });
  });

  group('estado do ano', () {
    test('lê encerramento e reabertura', () {
      final model = YearStatusModel.fromJson({
        'closed_at': '2027-06-30T23:59:00.000Z',
        'reopened_at': null,
      });

      expect(model.closedAt, isNotNull);
      expect(model.reopenedAt, isNull);
    });

    test('ano nunca encerrado vem com os dois nulos', () {
      final model = YearStatusModel.fromJson({
        'closed_at': null,
        'reopened_at': null,
      });

      expect(model.toJson()['closed_at'], isNull);
    });
  });

  group('convite', () {
    test('a prévia lê o estado e o clube', () {
      final model = InvitePreviewModel.fromJson(const {
        'status': 'claimed_by_me',
        'kind': 'founder',
        'role': 'president',
        'club_name': 'Lions Clube Modelo',
        'club_id': 'c1',
      });

      final entity = model.toEntity();
      expect(entity.status, InviteStatus.claimedByMe);
      expect(entity.kind, InviteKind.founder);
      expect(entity.role, ClubRole.president);
      expect(entity.clubName, 'Lions Clube Modelo');
      expect(entity.needsClub, isFalse);
    });

    test('estado de recusa vem só com o estado, e isso precisa ser lido', () {
      // A função não manda `kind`, `role` nem clube nos estados de recusa: quem
      // não vai prosseguir não precisa saber de que clube se tratava. Se o
      // model exigisse esses campos, a tela quebraria justamente no caso de
      // erro.
      final entity = InvitePreviewModel.fromJson(const {
        'status': 'unknown',
      }).toEntity();

      expect(entity.status, InviteStatus.unknown);
      expect(entity.clubName, isNull);
      expect(entity.clubId, isNull);
      expect(entity.canSignUp, isFalse);
    });

    test('o convite pendente lê código, cargo e prazo', () {
      final entity = PartnerInviteModel.fromJson(const {
        'code': 'LIONS-3F8PQR',
        'kind': 'partner',
        'role': 'secretary',
        'expires_at': '2026-08-07T00:00:00.000Z',
        'claimed_at': null,
      }).toEntity();

      expect(entity.code, 'LIONS-3F8PQR');
      expect(entity.role, ClubRole.secretary);
      expect(entity.claimedAt, isNull);
      expect(entity.isPending(DateTime.utc(2026, 8, 1)), isTrue);
      expect(entity.isPending(DateTime.utc(2026, 8, 8)), isFalse);
    });
  });

}
