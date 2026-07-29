import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:mocktail/mocktail.dart';

class _MockClubRepository extends Mock implements ClubRepository {}

/// Portas de autenticação, registrando o que foi pedido.
class _Auth {
  _Auth({this.signUpFails = false, this.signInFails = false});

  final bool signUpFails;
  final bool signInFails;
  int signUpCalls = 0;
  int signInCalls = 0;
  String? username;

  Future<Result<void>> signUp({
    required String username,
    required String password,
  }) async {
    signUpCalls++;
    this.username = username;
    return signUpFails
        ? const Result<void>.failure(Duplicate('já existe'))
        : const Result<void>.success(null);
  }

  Future<Result<void>> signIn({
    required String username,
    required String password,
  }) async {
    signInCalls++;
    return signInFails
        ? const Result<void>.failure(AuthFailure())
        : const Result<void>.success(null);
  }
}

RegisterClub _registerClub(ClubRepository repository, _Auth auth) =>
    RegisterClub(repository, SlugGenerator(), auth.signUp, auth.signIn);

const _year = LionsYear(2026);

const _draft = ClubDraft(
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12.345.678/0001-95',
  address: 'Av. Marechal Rondon, 1000',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '(69) 99999-0001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '(69) 99999-0002',
);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Av. Marechal Rondon, 1000',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'lions-ji-parana-7k2m',
);

void main() {
  setUpAll(() {
    registerFallbackValue(_draft);
    registerFallbackValue(_year);
  });

  group('endereço do clube', () {
    test('normaliza o nome: minúsculas, sem acento, com hífen', () {
      expect(
        SlugGenerator.slugify('Lions Clube de Ji-Paraná'),
        'lions-clube-de-ji-parana',
      );
    });

    test('remove pontuação e espaços sobrando', () {
      expect(SlugGenerator.slugify('  Lions   Clube!! '), 'lions-clube');
    });

    test('acrescenta um sufixo curto, que é o que impede varrer clubes', () {
      final slug = SlugGenerator(random: Random(1))('Lions Clube de Cacoal');

      expect(slug, startsWith('lions-clube-de-cacoal-'));
      expect(slug.split('-').last.length, 4);
    });

    test('o sufixo não usa caracteres ambíguos ao ditar por telefone', () {
      final generator = SlugGenerator(random: Random(7));
      for (var i = 0; i < 50; i++) {
        final suffix = generator('Clube').split('-').last;
        expect(suffix, isNot(matches('[aeiou01l]')));
      }
    });

    test('dois clubes de mesmo nome recebem endereços diferentes', () {
      final generator = SlugGenerator();
      final first = generator('Lions Clube de Ji-Paraná');
      final second = generator('Lions Clube de Ji-Paraná');
      expect(first, isNot(second));
    });
  });

  group('cadastro do clube', () {
    test(
      'guarda o CNPJ só com dígitos, para a máscara não duplicar clube',
      () async {
        final repository = _MockClubRepository();
        when(
          () => repository.register(
            draft: any(named: 'draft'),
            slug: any(named: 'slug'),
            presidentMemberName: any(named: 'presidentMemberName'),
          ),
        ).thenAnswer((_) async => const Result<Club>.success(_club));

        await _registerClub(repository, _Auth())(
          _draft,
          username: 'maria',
          password: 'segredo123',
        );

        final captured =
            verify(
                  () => repository.register(
                    draft: captureAny(named: 'draft'),
                    slug: any(named: 'slug'),
                    presidentMemberName: any(named: 'presidentMemberName'),
                  ),
                ).captured.single
                as ClubDraft;

        expect(captured.cnpj, '12345678000195');
      },
    );

    test('quem cadastra vira o associado presidente', () async {
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
        ),
      ).thenAnswer((_) async => const Result<Club>.success(_club));

      await _registerClub(repository, _Auth())(
        _draft,
        username: 'maria',
        password: 'segredo123',
      );

      verify(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: 'Maria Silva',
        ),
      ).called(1);
    });
  });

  group('a conta vem antes do clube', () {
    _MockClubRepository repositoryOk() {
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
        ),
      ).thenAnswer((_) async => const Result<Club>.success(_club));
      return repository;
    }

    test('cria a conta e só então cadastra o clube', () async {
      // Sem sessão o cadastro é recusado pela política do banco: é ela que diz
      // a quem dar o acesso.
      final auth = _Auth();
      final repository = repositoryOk();

      await _registerClub(repository, auth)(
        _draft,
        username: 'maria',
        password: 'segredo123',
      );

      expect(auth.signUpCalls, 1);
      expect(auth.username, 'maria');
      verify(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
        ),
      ).called(1);
    });

    test('conta que já existe entra em vez de recusar', () async {
      // Acontece quando uma tentativa anterior criou a conta e parou no CNPJ
      // digitado errado. Recusar obrigaria a inventar outro usuário para
      // corrigir um erro de digitação.
      final auth = _Auth(signUpFails: true);
      final repository = repositoryOk();

      final result = await _registerClub(repository, auth)(
        _draft,
        username: 'maria',
        password: 'segredo123',
      );

      expect(auth.signInCalls, 1);
      expect(result.isSuccess, isTrue);
    });

    test(
      'senha errada numa conta existente não cadastra clube nenhum',
      () async {
        final auth = _Auth(signUpFails: true, signInFails: true);
        final repository = _MockClubRepository();

        final result = await _registerClub(repository, auth)(
          _draft,
          username: 'maria',
          password: 'errada',
        );

        expect(result.failureOrNull, isA<AuthFailure>());
        verifyNever(
          () => repository.register(
            draft: any(named: 'draft'),
            slug: any(named: 'slug'),
            presidentMemberName: any(named: 'presidentMemberName'),
          ),
        );
      },
    );
  });

  group('encerramento do ano', () {
    test('encerra um ano aberto', () async {
      final repository = _MockClubRepository();
      when(
        () => repository.yearStatus('c1', _year),
      ).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
      when(
        () => repository.closeYear('c1', _year),
      ).thenAnswer((_) async => const Result<void>.success(null));

      final result = await CloseYear(repository)('c1', _year);

      expect(result.isSuccess, isTrue);
      verify(() => repository.closeYear('c1', _year)).called(1);
    });

    test('recusa encerrar de novo um ano já encerrado', () async {
      final repository = _MockClubRepository();
      when(() => repository.yearStatus('c1', _year)).thenAnswer(
        (_) async => Result.success(
          YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
        ),
      );

      final result = await CloseYear(repository)('c1', _year);

      expect(result.failureOrNull, isA<YearClosed>());
      verifyNever(() => repository.closeYear(any(), any()));
    });
  });

  group('estado do ano', () {
    test('ano sem registro está aberto', () {
      expect(YearStatus.open(_year).isClosed, isFalse);
      expect(YearStatus.open(_year).blocksWriting, isFalse);
    });

    test('ano encerrado trava a escrita', () {
      final status = YearStatus(year: _year, closedAt: DateTime(2027, 6, 30));
      expect(status.isClosed, isTrue);
      expect(status.blocksWriting, isTrue);
    });

    test('reabertura posterior ao encerramento libera a escrita de novo', () {
      final status = YearStatus(
        year: _year,
        closedAt: DateTime(2027, 6, 30),
        reopenedAt: DateTime(2027, 7, 15),
      );

      expect(status.isClosed, isFalse);
      // A informação da reabertura nunca some: aparece na faixa do ranking.
      expect(status.wasReopened, isTrue);
    });

    test('encerramento posterior a uma reabertura trava de novo', () {
      final status = YearStatus(
        year: _year,
        reopenedAt: DateTime(2027, 7, 15),
        closedAt: DateTime(2027, 7, 20),
      );

      expect(status.isClosed, isTrue);
    });
  });

  test('clube bloqueado é reconhecido pela entidade', () {
    expect(_club.isBlocked, isFalse);
    expect(_club.copyWith(blockedAt: DateTime(2026, 8)).isBlocked, isTrue);
  });
}
