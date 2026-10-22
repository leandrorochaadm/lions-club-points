import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:pocketbase/pocketbase.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../helpers/fake_pocketbase.dart';

/// Repositório que sempre falha, para verificar a travessia até o notifier.
class _FailingClubRepository implements ClubRepository {
  const _FailingClubRepository(this.failure);

  final Failure failure;

  @override
  Future<Result<Club>> currentClub() async => Result<Club>.failure(failure);

  @override
  Future<Result<FounderInvite>> founderInvite() async => Result<FounderInvite>.failure(failure);

  @override
  Future<Result<Club>> bySlug(String slug) async => Result<Club>.failure(failure);

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async => Result<ClubRegistration>.failure(failure);

  @override
  Future<Result<InvitePreview>> invitePreview(String code) async => Result<InvitePreview>.failure(failure);

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) async => Result<void>.failure(failure);

  @override
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId) async => Result<List<LionsYear>>.failure(failure);

  @override
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug) async =>
      Result<List<LionsYear>>.failure(failure);

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result<YearStatus>.failure(failure);

  @override
  Future<Result<YearStatus>> publicYearStatus(
    String slug,
    LionsYear year,
  ) async => Result<YearStatus>.failure(failure);

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async => Result<void>.failure(failure);
}

/// Lê o erro que um provider assíncrono expõe.
///
/// A assinatura viva é necessária porque o provider é auto-dispose: sem ela,
/// ele é descartado ainda em carregamento e o erro nunca chega.
Future<Object?> _clubError(ProviderContainer container) async {
  container.listen(currentClubProvider, (_, _) {}, fireImmediately: true);
  await pumpEventQueue();
  return container.read(currentClubProvider).error;
}

void main() {
  group('fronteira 1 — SDK para exceção tipada', () {
    test('nenhuma linha em .single() vira NotFoundException', () {
      final error = const sb.PostgrestException(
        message: 'no rows',
        code: 'PGRST116',
      );
      expect(mapSupabaseError(error), isA<NotFoundException>());
    });

    test('violação de unicidade vira DuplicateException com o campo', () {
      final error = const sb.PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
        details: 'Key (cnpj)=(12345678000195) already exists.',
      );

      final mapped = mapSupabaseError(error);
      expect(mapped, isA<DuplicateException>());
      expect((mapped as DuplicateException).field, 'cnpj');
    });

    test('código do gatilho de ano encerrado vira YearClosedException', () {
      final error = const sb.PostgrestException(
        message: 'O ano 2026 foi encerrado.',
        code: 'P0002',
      );
      expect(mapSupabaseError(error), isA<YearClosedException>());
    });

    test('código do gatilho de clube bloqueado vira ClubBlockedException', () {
      final error = const sb.PostgrestException(
        message: 'Clube bloqueado.',
        code: 'P0003',
      );
      expect(mapSupabaseError(error), isA<ClubBlockedException>());
    });

    test(
      'convite inválido percorre as três fronteiras como falha tipada',
      () async {
        // O caminho inteiro num caso só, porque é o que importa: `P0006` sai do
        // Postgres, vira exceção no mapeador, `Failure` no `guard`, e chega à
        // tela como tipo — nunca como texto de mensagem nem exceção crua.
        const error = sb.PostgrestException(
          message: 'Este convite não é válido.',
          code: 'P0006',
        );

        final mapped = mapSupabaseError(error);
        expect(mapped, isA<InvalidInviteException>());

        final result = await guard<void>(() async => throw mapped);
        expect(result.failureOrNull, isA<InvalidInvite>());

        // E `.unwrap()` a coloca no ramo de erro sem trocá-la por outra coisa.
        expect(
          () => const Result<String>.failure(InvalidInvite()).unwrap(),
          throwsA(isA<InvalidInvite>()),
        );
      },
    );

    test('recusa da RLS vira PermissionDeniedException', () {
      final error = const sb.PostgrestException(
        message: 'denied',
        code: '42501',
      );
      expect(mapSupabaseError(error), isA<PermissionDeniedException>());
    });

    test(
      'erro de rede é reconhecido pelo texto, sem depender da plataforma',
      () {
        // SocketException no celular, ClientException na web: o tipo muda, a
        // classificação não pode mudar junto.
        expect(
          mapSupabaseError(Exception('ClientException: Failed to fetch')),
          isA<NetworkException>(),
        );
        expect(
          mapSupabaseError(Exception('SocketException: Failed host lookup')),
          isA<NetworkException>(),
        );
      },
    );

    test('erro desconhecido não é classificado como outra coisa', () {
      expect(mapSupabaseError(Exception('vixe')), isA<UnexpectedException>());
    });
  });

  group('fronteira 2 — exceção tipada para Result', () {
    test('sucesso devolve o valor', () async {
      final result = await guard(() async => 42);
      expect(result.valueOrNull, 42);
    });

    test('exceção tipada vira falha, sem escapar', () async {
      final result = await guard<int>(
        () async => throw const NotFoundException(),
        notFoundLabel: 'a atividade',
      );

      expect(result.failureOrNull, isA<NotFound>());
      expect(result.failureOrNull!.message, contains('a atividade'));
    });

    test('ano encerrado chega com o ano na mensagem', () async {
      final result = await guard<void>(
        () async => throw const YearClosedException(),
        year: '2026-2027',
      );

      expect(result.failureOrNull, isA<YearClosed>());
      expect(result.failureOrNull!.message, contains('2026-2027'));
    });

    test('a mensagem de duplicidade é a do contexto, não a genérica', () async {
      final result = await guard<void>(
        () async => throw const DuplicateException(field: 'cnpj'),
        onDuplicate: (field) => Duplicate('Este clube já está na plataforma.', field: field),
      );

      expect(
        result.failureOrNull!.message,
        'Este clube já está na plataforma.',
      );
    });
  });

  group('fronteira 3 — Result para AsyncValue', () {
    test('unwrap devolve o valor no sucesso', () {
      expect(const Result<int>.success(7).unwrap(), 7);
    });

    test('unwrap lança a Failure, e nada além dela', () {
      expect(
        () => const Result<int>.failure(NetworkFailure()).unwrap(),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test(
      'falha do repositório chega ao provider como Failure tipada, nunca crua',
      () async {
        // É o teste que impede o bug mais caro do projeto: falha engolida,
        // tela em branco.
        final container = ProviderContainer(
          overrides: [
            clubRepositoryProvider.overrideWithValue(
              const _FailingClubRepository(NetworkFailure()),
            ),
          ],
        );
        addTearDown(container.dispose);

        final error = await _clubError(container);

        expect(error, isA<Failure>());
        expect(error, isA<NetworkFailure>());
      },
    );

    test(
      'ano encerrado atravessa como YearClosed, com a orientação certa',
      () async {
        final container = ProviderContainer(
          overrides: [
            clubRepositoryProvider.overrideWithValue(
              const _FailingClubRepository(YearClosed('2026-2027')),
            ),
          ],
        );
        addTearDown(container.dispose);

        final error = await _clubError(container);

        expect(error, isA<YearClosed>());
        expect(
          (error! as Failure).message,
          contains('administrador da plataforma'),
        );
      },
    );
  });

  group('sessão sem clube', () {
    test('vira um tipo próprio, não o "não encontrado" genérico', () async {
      // O cadastro interrompido no meio deixa a conta sem clube. O tipo é o
      // que importa: é por ele
      // que o `ErrorView` desvia para a `NoClubView`, que explica o caso e
      // oferece a saída. A mensagem daqui é só o rótulo curto.
      final result = await guard<void>(
        () async => throw const NotFoundException(),
        notFoundLabel: 'o seu clube',
        onNotFound: () => const NoClubForAccount(),
      );

      final failure = result.failureOrNull!;
      expect(failure, isA<NoClubForAccount>());
      expect(failure.message, isNot(contains('não encontr')));
    });

    test('sem onNotFound, continua o "não encontrado" de sempre', () async {
      final result = await guard<void>(
        () async => throw const NotFoundException(),
        notFoundLabel: 'a atividade',
      );

      expect(result.failureOrNull, isA<NotFound>());
    });
  });

  group('falhas que apontam campo', () {
    test('validação e duplicidade sabem qual campo destacar', () {
      const validation = ValidationFailure('Confira', field: 'note');
      const duplicate = Duplicate('Já existe', field: 'cnpj');

      expect(validation, isA<FieldFailure>());
      expect(duplicate, isA<FieldFailure>());
      expect((validation as FieldFailure).field, 'note');
      expect((duplicate as FieldFailure).field, 'cnpj');
    });

    test('as demais falhas não apontam campo nenhum', () {
      expect(const NetworkFailure(), isNot(isA<FieldFailure>()));
      expect(const PermissionDenied(), isNot(isA<FieldFailure>()));
    });
  });

  group('mensagens', () {
    test('toda falha tem mensagem em português, sem jargão de software', () {
      final failures = <Failure>[
        const NotFound(),
        const PermissionDenied(),
        const YearClosed('2026-2027'),
        const ClubBlocked(),
        const NetworkFailure(),
        const UnexpectedFailure(),
        const AuthFailure(),
        const NoClubForAccount(),
      ];

      for (final failure in failures) {
        expect(failure.message, isNotEmpty);
        for (final jargon in ['erro', 'exception', 'null', 'requisição']) {
          expect(
            failure.message.toLowerCase(),
            isNot(contains(jargon)),
            reason: '${failure.runtimeType}: ${failure.message}',
          );
        }
      }
    });
  });

  test('ClubRole traduz o cargo para a interface', () {
    expect(ClubRole.president.label, 'Presidente');
    expect(ClubRole.fromValue('secretary'), ClubRole.secretary);
    expect(
      const ClubAccess(
        id: '1',
        clubId: 'c',
        role: ClubRole.president,
        memberId: 'm',
        memberName: 'Maria Silva',
        authUserId: 'u',
      ).memberName,
      'Maria Silva',
    );
  });

  group('fronteira 1 — PocketBase', () {
    ClientException failing(int status, [Map<String, dynamic>? body]) => ClientException(
      statusCode: status,
      response: body ?? FakePocketBase.errorBody(status),
    );

    test('batch com CNPJ repetido chega ao onDuplicate com o campo', () async {
      String? received;
      final result = await guard<void>(
        () async => throw mapPocketBaseError(
          failing(
            400,
            FakePocketBase.batchError(
              0,
              FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('cnpj')),
            ),
          ),
        ),
        onDuplicate: (field) {
          received = field;
          return Duplicate('x', field: field);
        },
      );
      expect(result, isA<Result<void>>());
      expect(received, 'cnpj');
    });

    test('404 vira NotFound com o rótulo', () async {
      final result = await guard<void>(
        () async => throw mapPocketBaseError(failing(404)),
        notFoundLabel: 'o associado',
      );
      expect(result.failureOrNull, isA<NotFound>().having((f) => f.what, 'what', 'o associado'));
    });

    test('429 vira NetworkFailure', () async {
      final result = await guard<void>(() async => throw mapPocketBaseError(failing(429)));
      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
