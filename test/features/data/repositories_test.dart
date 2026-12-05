import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/members/data/repositories/member_repository_impl.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockMemberDataSource extends Mock implements MemberRemoteDataSource {}

class _MockActivityDataSource extends Mock implements ActivityRemoteDataSource {}

class _MockRankingDataSource extends Mock implements RankingRemoteDataSource {}

class _MockClubDataSource extends Mock implements ClubRemoteDataSource {}

const _year = LionsYear(2026);

const _memberModel = MemberModel(
  id: 'm1',
  clubId: 'c1',
  firstName: 'Maria',
  lastName: 'Silva',
  active: true,
);

const _clubModel = ClubModel(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsapp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsapp: '69999990002',
  slug: 'modelo-7k2m',
);

const _draft = ClubDraft(
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
);

const _partnerInviteModel = PartnerInviteModel(
  code: 'LIONS-3F8PQR',
  role: 'secretary',
);

const _inviteSignUp = InviteSignUp(
  code: 'LIONS-7K2MPX',
  fullName: 'Carlos Souza',
  whatsApp: '(69) 99999-0002',
  password: 'reuniao2026',
  confirmation: 'reuniao2026',
  kind: InviteKind.partner,
  role: ClubRole.secretary,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_clubModel);
  });

  group('associados', () {
    test('a lista chega convertida em entidades', () async {
      final remote = _MockMemberDataSource();
      when(() => remote.list('c1')).thenAnswer((_) async => [_memberModel]);

      final result = await MemberRepositoryImpl(remote).list('c1');

      expect(result.valueOrNull?.single.fullName, 'Maria Silva');
    });

    test('nome repetido vira falha com a mensagem do contexto', () async {
      final remote = _MockMemberDataSource();
      when(
        () => remote.add(
          clubId: any(named: 'clubId'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
        ),
      ).thenThrow(const DuplicateException());

      final result = await MemberRepositoryImpl(
        remote,
      ).add(clubId: 'c1', firstName: 'Maria', lastName: 'Silva');

      expect(result.failureOrNull, isA<Duplicate>());
      expect(
        result.failureOrNull!.message,
        'Já existe um associado com este nome no clube.',
      );
    });

    test('associado inexistente vira NotFound com o rótulo certo', () async {
      final remote = _MockMemberDataSource();
      when(
        () => remote.setActive(memberId: 'm9', active: false),
      ).thenThrow(const NotFoundException());

      final result = await MemberRepositoryImpl(
        remote,
      ).setActive(memberId: 'm9', active: false);

      expect(result.failureOrNull!.message, contains('este associado'));
    });

    test('a colagem em lote chega convertida', () async {
      final remote = _MockMemberDataSource();
      when(
        () => remote.addMany(
          clubId: any(named: 'clubId'),
          names: any(named: 'names'),
        ),
      ).thenAnswer((_) async => [_memberModel]);

      final result = await MemberRepositoryImpl(
        remote,
      ).addMany(clubId: 'c1', names: [(firstName: 'Maria', lastName: 'Silva')]);

      expect(result.valueOrNull?.length, 1);
    });
  });

  group('participações', () {
    ActivityModel model({DateTime? canceledAt}) => ActivityModel(
      id: 'a1',
      clubId: 'c1',
      activityTypeId: 't1',
      name: 'Reunião',
      date: DateTime(2026, 8, 5),
      points: 10,
      canceledAt: canceledAt,
      activityType: const {'name': 'Reunião ordinária'},
    );

    test('a lista do ano chega convertida', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.listByYear('c1', 2026),
      ).thenAnswer((_) async => [model()]);

      final result = await ActivityRepositoryImpl(
        remote,
      ).listByYear('c1', _year);

      expect(result.valueOrNull?.single.typeName, 'Reunião ordinária');
    });

    test(
      'escrever em ano encerrado vira YearClosed com o ano da atividade',
      () async {
        // O ano que trava é o **da data da atividade**, não o de hoje.
        final remote = _MockActivityDataSource();
        when(
          () => remote.create(
            clubId: any(named: 'clubId'),
            activityTypeId: any(named: 'activityTypeId'),
            name: any(named: 'name'),
            date: any(named: 'date'),
            points: any(named: 'points'),
          ),
        ).thenThrow(const YearClosedException());

        final result = await ActivityRepositoryImpl(remote).create(
          clubId: 'c1',
          activityTypeId: 't1',
          name: 'Reunião de junho',
          date: DateTime(2027, 6, 20),
          points: 10,
        );

        expect(result.failureOrNull, isA<YearClosed>());
        expect(result.failureOrNull!.message, contains('2026-2027'));
      },
    );

    test('recusa da RLS vira PermissionDenied', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.cancel('a1'),
      ).thenThrow(const PermissionDeniedException());

      final result = await ActivityRepositoryImpl(remote).cancel('a1');

      expect(result.failureOrNull, isA<PermissionDenied>());
    });

    test('a presença salva devolve sucesso', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.saveAttendance(
          clubId: any(named: 'clubId'),
          activityId: any(named: 'activityId'),
          presentMemberIds: any(named: 'presentMemberIds'),
        ),
      ).thenAnswer((_) async {});

      final result = await ActivityRepositoryImpl(remote).saveAttendance(
        clubId: 'c1',
        activityId: 'a1',
        presentMemberIds: {'m1'},
      );

      expect(result.isSuccess, isTrue);
    });

    test('editar para dentro de ano encerrado também nomeia o ano', () async {
      // Caminho distinto do `create`: aqui a atividade já existe e está sendo
      // movida para uma data de ano encerrado. Sem o `year` na chamada, a
      // mensagem diria "o ano selecionado", e o secretário não saberia **qual**
      // ano recusou a mudança.
      final remote = _MockActivityDataSource();
      when(
        () => remote.update(
          id: any(named: 'id'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          points: any(named: 'points'),
        ),
      ).thenThrow(const YearClosedException());

      final result = await ActivityRepositoryImpl(remote).update(
        id: 'a1',
        activityTypeId: 't1',
        name: 'Reunião',
        // Junho: ainda é o ano leonístico que começou em julho do ano anterior.
        date: DateTime(2026, 6, 20),
        points: 10,
      );

      expect(result.failureOrNull, isA<YearClosed>());
      expect(result.failureOrNull!.message, contains('2025-2026'));
    });

    test('participação apagada vira NotFound com o rótulo da tela', () async {
      // A semente do formulário de edição. O rótulo é o que o usuário lê: "não
      // encontramos esta participação" em vez de um "não encontrado" seco.
      final remote = _MockActivityDataSource();
      when(() => remote.byId('a1')).thenThrow(const NotFoundException());

      final result = await ActivityRepositoryImpl(remote).byId('a1');

      expect(result.failureOrNull, isA<NotFound>());
      expect(result.failureOrNull!.message, contains('esta participação'));
    });

    test('tipo com nome repetido vira falha apontando o campo', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.createType(
          clubId: any(named: 'clubId'),
          name: any(named: 'name'),
          defaultPoints: any(named: 'defaultPoints'),
        ),
      ).thenThrow(const DuplicateException());

      final result = await ActivityTypeRepositoryImpl(
        remote,
      ).create(clubId: 'c1', name: 'Evento', defaultPoints: 20);

      expect((result.failureOrNull! as Duplicate).field, 'name');
    });

    // REQ-051: the production repository saves activities with a date range
    test('should implement ActivityDateRangeWriter', () {
      expect(ActivityRepositoryImpl(_MockActivityDataSource()), isA<ActivityDateRangeWriter>());
    });

    // REQ-051: a campaign from 12/20 to 12/22 reaches the data source with both dates
    test('should pass start and end dates to the data source', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.create(
          clubId: any(named: 'clubId'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          endDate: any(named: 'endDate'),
          points: any(named: 'points'),
        ),
      ).thenAnswer((_) async => model());

      final result = await ActivityRepositoryImpl(remote).createWithDateRange(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Campanha',
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
        points: 10,
      );

      expect(result.valueOrNull?.id, 'a1');
      verify(
        () => remote.create(
          clubId: 'c1',
          activityTypeId: 't1',
          name: 'Campanha',
          date: DateTime(2026, 12, 20),
          endDate: DateTime(2026, 12, 22),
          points: 10,
        ),
      ).called(1);
    });

    // REQ-051: an end before the start refused by the database becomes a validation failure
    test('should map a check violation on createWithDateRange to ValidationFailure', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.create(
          clubId: any(named: 'clubId'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          endDate: any(named: 'endDate'),
          points: any(named: 'points'),
        ),
      ).thenThrow(const ValidationException());

      final result = await ActivityRepositoryImpl(remote).createWithDateRange(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Campanha',
        startDate: DateTime(2026, 12, 22),
        endDate: DateTime(2026, 12, 20),
        points: 10,
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
    });

    // REQ-051: the closed year is named after the start date of the activity
    test('should name the lions year of the start date when the year is closed', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.create(
          clubId: any(named: 'clubId'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          endDate: any(named: 'endDate'),
          points: any(named: 'points'),
        ),
      ).thenThrow(const YearClosedException());

      final result = await ActivityRepositoryImpl(remote).createWithDateRange(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Campanha',
        startDate: DateTime(2027, 6, 30),
        endDate: DateTime(2027, 7, 2),
        points: 10,
      );

      expect(result.failureOrNull, isA<YearClosed>());
      expect(result.failureOrNull!.message, contains('2026-2027'));
    });

    // REQ-051: changing the dates of a deleted activity reports it as not found
    test('should map not found on updateWithDateRange', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.update(
          id: any(named: 'id'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          endDate: any(named: 'endDate'),
          points: any(named: 'points'),
        ),
      ).thenThrow(const NotFoundException());

      final result = await ActivityRepositoryImpl(remote).updateWithDateRange(
        id: 'a1',
        activityTypeId: 't1',
        name: 'Campanha',
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
        points: 10,
      );

      expect(result.failureOrNull, isA<NotFound>());
      expect(result.failureOrNull!.message, contains('esta participação'));
    });

    // REQ-051: the legacy create sends no end date to the data source
    test('should keep calling the data source without end date on the old create', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.create(
          clubId: any(named: 'clubId'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          endDate: any(named: 'endDate'),
          points: any(named: 'points'),
        ),
      ).thenAnswer((_) async => model());

      await ActivityRepositoryImpl(
        remote,
      ).create(clubId: 'c1', activityTypeId: 't1', name: 'Reunião', date: DateTime(2026, 8, 5), points: 10);

      verify(
        () => remote.create(
          clubId: 'c1',
          activityTypeId: 't1',
          name: 'Reunião',
          date: DateTime(2026, 8, 5),
          endDate: null,
          points: 10,
        ),
      ).called(1);
    });
  });

  group('ranking', () {
    test('as pontuações chegam convertidas, sem posição', () async {
      final remote = _MockRankingDataSource();
      when(() => remote.scores('c1', 2026)).thenAnswer(
        (_) async => const [
          MemberScoreModel(
            memberId: 'm1',
            fullName: 'Maria Silva',
            points: 120,
            participations: 12,
            position: 1,
          ),
        ],
      );

      final result = await RankingRepositoryImpl(remote).scores('c1', _year);

      // A entidade de domínio não carrega posição: quem a decide é
      // `Ranking.from`.
      expect(result.valueOrNull?.single.points, 120);
    });

    test('slug inexistente vira NotFound do clube', () async {
      final remote = _MockRankingDataSource();
      when(
        () => remote.publicScores('nao-existe', 2026),
      ).thenThrow(const NotFoundException());

      final result = await RankingRepositoryImpl(
        remote,
      ).publicScores('nao-existe', _year);

      expect(result.failureOrNull!.message, contains('este clube'));
    });

    test(
      'extrato público de quem não está no ranking responde não encontrado',
      () async {
        // Dirigente do ano e quem saiu do clube caem aqui: a função devolve
        // cabeçalho vazio, e isso vira NotFound.
        final remote = _MockRankingDataSource();
        when(
          () => remote.publicStatementHeader(
            slug: any(named: 'slug'),
            year: any(named: 'year'),
            memberId: any(named: 'memberId'),
          ),
        ).thenAnswer((_) async => null);

        final result = await RankingRepositoryImpl(remote).publicStatement(
          slug: 'modelo-7k2m',
          year: _year,
          memberId: 'm-dirigente',
        );

        expect(result.failureOrNull, isA<NotFound>());
      },
    );

    test(
      'extrato público de quem concorre traz nome, posição e lançamentos',
      () async {
        final remote = _MockRankingDataSource();
        when(
          () => remote.publicStatementHeader(
            slug: any(named: 'slug'),
            year: any(named: 'year'),
            memberId: any(named: 'memberId'),
          ),
        ).thenAnswer(
          (_) async => const MemberScoreModel(
            memberId: 'm1',
            fullName: 'Maria Silva',
            points: 120,
            participations: 12,
            position: 1,
          ),
        );
        when(
          () => remote.publicStatement(
            slug: any(named: 'slug'),
            year: any(named: 'year'),
            memberId: any(named: 'memberId'),
          ),
        ).thenAnswer(
          (_) async => [
            StatementEntryModel(
              entryDate: DateTime(2026, 8, 5),
              label: 'Reunião ordinária',
              points: 10,
            ),
          ],
        );

        final result = await RankingRepositoryImpl(remote).publicStatement(
          slug: 'modelo-7k2m',
          year: _year,
          memberId: 'm1',
        );

        final statement = result.valueOrNull!;
        expect(statement.memberName, 'Maria Silva');
        expect(statement.position, 1);
        expect(statement.total, 10);
      },
    );

    test('a tabela de pontos vem numa lista só, em ordem alfabética', () async {
      // Eram duas listas, e a ordem valia dentro de cada grupo. Com um catálogo,
      // a ordenação é global — e continua sendo do domínio, em `PointsTable.from`.
      final remote = _MockRankingDataSource();
      when(() => remote.publicPointsTable('s')).thenAnswer(
        (_) async => const [
          PointsTableRowModel(name: 'Reunião ordinária', points: 10),
          PointsTableRowModel(
            name: 'Campanha',
            description: 'Ação em prol da comunidade.',
            points: 15,
          ),
          PointsTableRowModel(name: 'Doação', points: 10),
        ],
      );

      final table = (await RankingRepositoryImpl(
        remote,
      ).publicPointsTable('s')).valueOrNull!;

      expect(table.rows.map((row) => row.name), [
        'Campanha',
        'Doação',
        'Reunião ordinária',
      ]);
      expect(table.rows.first.description, 'Ação em prol da comunidade.');
    });
  });

  group('clube', () {
    test('CNPJ repetido avisa que o clube já está na plataforma', () async {
      final remote = _MockClubDataSource();
      when(
        () => remote.register(club: any(named: 'club')),
      ).thenThrow(const DuplicateException(field: 'cnpj'));

      final result = await ClubRepositoryImpl(
        remote,
      ).register(draft: _draft, slug: 'modelo-7k2m');

      expect(result.failureOrNull!.message, contains('já está na plataforma'));
      // A mensagem não revela quem administra o clube.
      expect(result.failureOrNull!.message, contains('próprio clube'));
    });

    test('outra coluna única sai genérica, sem apontar campo', () async {
      // O slug também é único, e dizer qual dado colidiu confirmaria a
      // existência de um cadastro alheio a quem só está preenchendo um
      // formulário.
      final remote = _MockClubDataSource();
      when(
        () => remote.register(club: any(named: 'club')),
      ).thenThrow(const DuplicateException(field: 'slug'));

      final result = await ClubRepositoryImpl(
        remote,
      ).register(draft: _draft, slug: 'modelo-7k2m');

      final failure = result.failureOrNull! as Duplicate;
      expect(failure.field, isNull);
      expect(failure.message, isNot(contains('slug')));
    });

    test('o convite do outro cargo sobe convertido em entidade', () async {
      final remote = _MockClubDataSource();
      when(() => remote.register(club: any(named: 'club'))).thenAnswer(
        (_) async => (club: _clubModel, partnerInvite: _partnerInviteModel),
      );

      final result = await ClubRepositoryImpl(
        remote,
      ).register(draft: _draft, slug: 'modelo-7k2m');

      expect(result.valueOrNull!.partnerInvite.code, 'LIONS-3F8PQR');
      expect(result.valueOrNull!.partnerInvite.role, ClubRole.secretary);
    });

    test('o aceite separa nome e sobrenome e normaliza o número', () async {
      final remote = _MockClubDataSource();
      when(
        () => remote.acceptInvite(
          code: any(named: 'code'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          whatsApp: any(named: 'whatsApp'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async {});

      await ClubRepositoryImpl(remote).acceptInvite(_inviteSignUp);

      verify(
        () => remote.acceptInvite(
          code: 'LIONS-7K2MPX',
          firstName: 'Carlos',
          lastName: 'Souza',
          whatsApp: '69999990002',
          role: 'secretary',
        ),
      ).called(1);
    });

    test(
      'nome já usado no clube aponta o campo, sem dizer de quem é',
      () async {
        // Confirmar o nome do outro dirigente a quem está preenchendo um
        // formulário entregaria dado de terceiro. A mensagem pede a conferência
        // e para aí.
        final remote = _MockClubDataSource();
        when(
          () => remote.acceptInvite(
            code: any(named: 'code'),
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            whatsApp: any(named: 'whatsApp'),
            role: any(named: 'role'),
          ),
        ).thenThrow(const DuplicateException());

        final result = await ClubRepositoryImpl(
          remote,
        ).acceptInvite(_inviteSignUp);

        final failure = result.failureOrNull! as Duplicate;
        expect(failure.field, InviteSignUpFields.fullName);
        expect(failure.message, isNot(contains('Carlos')));
      },
    );

    test('convite inválido sobe como falha tipada', () async {
      final remote = _MockClubDataSource();
      when(
        () => remote.invitePreview(any()),
      ).thenThrow(const InvalidInviteException());

      final result = await ClubRepositoryImpl(
        remote,
      ).invitePreview('LIONS-7K2MPX');

      expect(result.failureOrNull, isA<InvalidInvite>());
    });

    test('a prévia chega convertida em entidade', () async {
      final remote = _MockClubDataSource();
      when(() => remote.invitePreview('LIONS-7K2MPX')).thenAnswer(
        (_) async => const InvitePreviewModel(
          status: 'valid',
          kind: 'founder',
          clubName: null,
        ),
      );

      final result = await ClubRepositoryImpl(
        remote,
      ).invitePreview('LIONS-7K2MPX');

      expect(result.valueOrNull!.canSignUp, isTrue);
      expect(result.valueOrNull!.needsClub, isTrue);
    });

    test('ano sem registro é ano aberto, não dado faltando', () async {
      final remote = _MockClubDataSource();
      when(() => remote.yearStatus('c1', 2026)).thenAnswer((_) async => null);

      final result = await ClubRepositoryImpl(remote).yearStatus('c1', _year);

      expect(result.valueOrNull!.isClosed, isFalse);
    });

    test('ano encerrado chega com a data', () async {
      final remote = _MockClubDataSource();
      when(() => remote.yearStatus('c1', 2026)).thenAnswer(
        (_) async => YearStatusModel(closedAt: DateTime(2027, 6, 30)),
      );

      final result = await ClubRepositoryImpl(remote).yearStatus('c1', _year);

      expect(result.valueOrNull!.isClosed, isTrue);
    });

    test('os anos com atividade viram anos leonísticos', () async {
      final remote = _MockClubDataSource();
      when(
        () => remote.yearsWithActivity('c1'),
      ).thenAnswer((_) async => [2026, 2025]);

      final result = await ClubRepositoryImpl(remote).yearsWithActivity('c1');

      expect(result.valueOrNull!.map((year) => year.label), [
        '2026-2027',
        '2025-2026',
      ]);
    });

    test('a lista de acessos traz o nome do associado vinculado', () async {
      final remote = _MockClubDataSource();
      when(() => remote.accesses('c1')).thenAnswer(
        (_) async => [
          {
            'id': 'ac1',
            'club_id': 'c1',
            'role': 'president',
            'member_id': 'm1',
            'auth_user_id': 'u1',
            'member': {'first_name': 'Maria', 'last_name': 'Silva'},
          },
        ],
      );

      final result = await ClubAccessRepositoryImpl(remote).list('c1');
      final access = result.valueOrNull!.single;

      expect(access.role, ClubRole.president);
      expect(access.memberName, 'Maria Silva');
    });

    test('devolver o acesso responde com o login da pessoa', () async {
      // A senha volta a ser o WhatsApp dela, e é esse número que a tela mostra
      // na mensagem pronta — o presidente não precisa comunicar mais nada.
      final remote = _MockClubDataSource();
      when(
        () => remote.resetAccess('secretary'),
      ).thenAnswer((_) async => '69999990002');

      final result = await ClubAccessRepositoryImpl(
        remote,
      ).resetAccess(ClubRole.secretary);

      expect(result.valueOrNull, '69999990002');
    });

    test('cargo vago ao devolver acesso vira falha tipada', () async {
      final remote = _MockClubDataSource();
      when(
        () => remote.resetAccess('secretary'),
      ).thenThrow(const NotFoundException());

      final result = await ClubAccessRepositoryImpl(
        remote,
      ).resetAccess(ClubRole.secretary);

      expect(result.failureOrNull, isA<NotFound>());
      expect(result.failureOrNull!.message, contains('esse acesso'));
    });
  });

  group('o catálogo único e a causa global', () {
    test('o tipo chega convertido, com a descrição', () async {
      final remote = _MockActivityDataSource();
      when(() => remote.listTypes('c1', onlyOffered: true)).thenAnswer(
        (_) async => const [
          ActivityTypeModel(
            id: 't1',
            clubId: 'c1',
            name: 'Doação',
            description: 'Doação de bem ou valor.',
            defaultPoints: 10,
          ),
        ],
      );

      final result = await ActivityTypeRepositoryImpl(remote).list('c1');

      expect(result.valueOrNull!.single.isOffered, isTrue);
      expect(result.valueOrNull!.single.description, 'Doação de bem ou valor.');
    });

    test('o teto do banco vira a falha tipada do teto', () async {
      // A tradução completa: gatilho → exceção → falha. Sem ela, a recusa do
      // banco viraria "tente de novo" e o secretário tentaria para sempre.
      final remote = _MockActivityDataSource();
      when(
        () => remote.createType(
          clubId: any(named: 'clubId'),
          name: any(named: 'name'),
          defaultPoints: any(named: 'defaultPoints'),
          description: any(named: 'description'),
        ),
      ).thenThrow(const ActivityTypeLimitException());

      final result = await ActivityTypeRepositoryImpl(remote).create(
        clubId: 'c1',
        name: 'O vigésimo primeiro',
        defaultPoints: 5,
      );

      expect(result.failureOrNull, isA<ActivityTypeLimitReached>());
      expect((result.failureOrNull! as FieldFailure).field, 'name');
    });

    // REQ-082: the same repository of the catalog writes the flag Conta na sequência
    test('ActivityTypeRepositoryImpl is an ActivityTypeStreakWriter', () {
      expect(ActivityTypeRepositoryImpl(_MockActivityDataSource()), isA<ActivityTypeStreakWriter>());
    });

    // REQ-082: 'Reunião ordinária' arrives converted with the flag
    test('the type arrives with countsForStreak', () async {
      final remote = _MockActivityDataSource();
      when(() => remote.listTypes('c1', onlyOffered: true)).thenAnswer(
        (_) async => const [
          ActivityTypeModel(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 5, countsForStreak: true),
        ],
      );

      final result = await ActivityTypeRepositoryImpl(remote).list('c1');

      expect(result.valueOrNull!.single.countsForStreak, isTrue);
    });

    // REQ-082: the board marks 'Campanha comunitária': the repository passes id and value to the data source
    test('setCountsForStreak passes id and value to the data source', () async {
      final remote = _MockActivityDataSource();
      when(() => remote.setTypeCountsForStreak(id: 't3', value: true)).thenAnswer((_) async {});

      final result = await ActivityTypeRepositoryImpl(remote).setCountsForStreak(id: 't3', value: true);

      expect(result, isA<Success<void>>());
      verify(() => remote.setTypeCountsForStreak(id: 't3', value: true)).called(1);
    });

    // REQ-082: a network failure while writing the flag arrives typed
    test('setCountsForStreak turns a network exception into a typed failure', () async {
      final remote = _MockActivityDataSource();
      when(
        () => remote.setTypeCountsForStreak(
          id: any(named: 'id'),
          value: any(named: 'value'),
        ),
      ).thenThrow(const NetworkException());

      final result = await ActivityTypeRepositoryImpl(remote).setCountsForStreak(id: 't3', value: true);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('as causas globais chegam convertidas', () async {
      final remote = _MockActivityDataSource();
      when(() => remote.listGlobalCauses()).thenAnswer(
        (_) async => const [GlobalCauseModel(id: 'causa-4', name: 'Fome')],
      );

      final result = await GlobalCauseRepositoryImpl(remote).list();

      expect(result.valueOrNull!.single.name, 'Fome');
      expect(result.valueOrNull!.single.isOffered, isTrue);
    });

    test('a falha de rede na leitura das causas chega tipada', () async {
      final remote = _MockActivityDataSource();
      when(() => remote.listGlobalCauses()).thenThrow(const NetworkException());

      final result = await GlobalCauseRepositoryImpl(remote).list();

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('lançar participação em ano encerrado vira YearClosed com o ano da data', () async {
      // O ano que bloqueia é o **da participação**, não o de hoje: lançar em
      // julho uma participação de junho esbarra no ano anterior.
      final remote = _MockActivityDataSource();
      when(
        () => remote.create(
          clubId: any(named: 'clubId'),
          activityTypeId: any(named: 'activityTypeId'),
          name: any(named: 'name'),
          date: any(named: 'date'),
          points: any(named: 'points'),
          note: any(named: 'note'),
          globalCauseId: any(named: 'globalCauseId'),
        ),
      ).thenThrow(const YearClosedException());

      final result = await ActivityRepositoryImpl(remote).create(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Reunião',
        date: DateTime(2026, 6, 30),
        points: 10,
      );

      expect(result.failureOrNull, isA<YearClosed>());
      expect(result.failureOrNull!.message, contains('2025-2026'));
    });
  });
}
