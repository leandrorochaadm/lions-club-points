import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:mocktail/mocktail.dart';

class _MockClubRepository extends Mock implements ClubRepository {}

/// Portas de autenticação, registrando o que foi pedido de cada conta.
class _Auth {
  _Auth({this.signUpFails = false});

  /// O número do presidente já pertence a outra conta.
  final bool signUpFails;

  int signUpCalls = 0;
  int signOutCalls = 0;
  int deleteCalls = 0;

  String? presidentLogin;
  String? presidentPassword;

  Future<Result<void>> signUp({
    required String username,
    required String password,
  }) async {
    signUpCalls++;
    presidentLogin = username;
    presidentPassword = password;
    return signUpFails
        ? const Result<void>.failure(AccountTaken())
        : const Result<void>.success(null);
  }

  /// Desfaz a sessão do presidente quando o cadastro não chega ao fim.
  Future<Result<void>> signOut() async {
    signOutCalls++;
    return const Result<void>.success(null);
  }

  /// Apaga a conta do presidente no mesmo desfazer — é o que devolve o número
  /// para uma nova tentativa.
  Future<Result<void>> deleteOrphanAccount() async {
    deleteCalls++;
    return const Result<void>.success(null);
  }

}

RegisterClub _registerClub(ClubRepository repository, _Auth auth) =>
    RegisterClub(
      repository,
      SlugGenerator(),
      auth.signUp,
      auth.signOut,
      auth.deleteOrphanAccount,
    );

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
    _MockClubRepository repositoryOk() {
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.success(
          ClubRegistration(club: _club, secretaryHasAccess: true),
        ),
      );
      return repository;
    }

    test('o login das duas pessoas é o WhatsApp, só com dígitos', () async {
      // Nada a inventar nem a anotar: o número já está no formulário, e cada
      // um sabe o próprio de cor.
      final auth = _Auth();
      final repository = repositoryOk();
      await _registerClub(repository, auth)(_draft);

      expect(auth.presidentLogin, '69999990001');
      // O do secretário vai para o banco: a conta dele nasce na transação do
      // clube, e não numa chamada à parte.
      final capturado =
          verify(
                () => repository.register(
                  draft: any(named: 'draft'),
                  slug: any(named: 'slug'),
                  presidentMemberName: any(named: 'presidentMemberName'),
                  secretaryMemberName: any(named: 'secretaryMemberName'),
                  secretaryLogin: captureAny(named: 'secretaryLogin'),
                ),
              ).captured.single
              as String?;
      expect(capturado, '69999990002');
    });

    test('a senha inicial é o mesmo número', () async {
      final auth = _Auth();
      await _registerClub(repositoryOk(), auth)(_draft);

      // A do presidente é conferida aqui; a do secretário é o mesmo número,
      // e quem a grava é o banco — ver `create_login`.
      expect(auth.presidentPassword, auth.presidentLogin);
    });

    test('a sessão do presidente é aberta antes do cadastro', () async {
      // Sem sessão o banco recusa: é ela que diz a quem dar o acesso.
      final auth = _Auth();
      final repository = repositoryOk();

      await _registerClub(repository, auth)(_draft);

      expect(auth.signUpCalls, 1);
      verify(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      ).called(1);
    });

    test('o secretário sai do cadastro pronto para entrar', () async {
      final auth = _Auth();
      final result = await _registerClub(repositoryOk(), auth)(_draft);

      expect(result.valueOrNull!.secretaryIsReady, isTrue);
      expect(result.valueOrNull!.secretaryLogin, '69999990002');
    });

    test('número do secretário já usado derruba o cadastro inteiro', () async {
      // A recusa nasce dentro da transação, ao criar a conta dele: ou o clube
      // sai com as duas pessoas prontas, ou não sai. E a falha aponta o campo
      // do secretário, que é onde se corrige.
      final auth = _Auth();
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.failure(AccountTaken()),
      );

      final result = await _registerClub(repository, auth)(_draft);

      final failure = result.failureOrNull;
      expect(failure, isA<ValidationFailure>());
      expect(
        (failure! as ValidationFailure).field,
        ClubDraftFields.secretaryWhatsApp,
      );
      // E a conta do presidente não fica para trás.
      expect(auth.deleteCalls, 1);
      expect(auth.signOutCalls, 1);
    });

    test('quem diz que o secretário está pronto é o banco', () async {
      // A tela deduzia pela conta criada, e conta criada não é acesso
      // concedido: o vínculo nasce dentro da transação, sob condições que o
      // aplicativo não repete. Anunciar acesso que não existe manda o
      // secretário para uma sessão sem clube.
      final auth = _Auth();
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.success(
          ClubRegistration(club: _club, secretaryHasAccess: false),
        ),
      );

      final result = await _registerClub(repository, auth)(_draft);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.secretaryIsReady, isFalse);
    });

    group('o cadastro recusa antes de criar conta nenhuma', () {
      test('nome do presidente sem sobrenome', () async {
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(presidentName: 'Maria'),
        );

        final failure = result.failureOrNull;
        expect(failure, isA<ValidationFailure>());
        expect(
          (failure! as ValidationFailure).field,
          ClubDraftFields.presidentName,
        );
        expect(auth.signUpCalls, 0);
      });

      test('nome do secretário sem sobrenome', () async {
        // O caso silencioso: o banco exige nome e sobrenome para criar o
        // associado, e sem associado não há a quem dar o acesso. A conta
        // nascia mesmo assim, e o secretário caía numa sessão sem clube.
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(secretaryName: 'Carlos'),
        );

        expect(
          (result.failureOrNull! as ValidationFailure).field,
          ClubDraftFields.secretaryName,
        );
        expect(auth.signUpCalls, 0);
      });

      test('WhatsApp que não é um número', () async {
        // O login e a senha inicial **são** o número. Vazio viraria o endereço
        // técnico `@clube.invalid`, e o banco criaria uma conta sem dono.
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(secretaryWhatsApp: '  '),
        );

        expect(
          (result.failureOrNull! as ValidationFailure).field,
          ClubDraftFields.secretaryWhatsApp,
        );
        expect(auth.signUpCalls, 0);
      });

      test('WhatsApp do presidente incompleto', () async {
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(presidentWhatsApp: '(69) 9999'),
        );

        expect(
          (result.failureOrNull! as ValidationFailure).field,
          ClubDraftFields.presidentWhatsApp,
        );
        expect(auth.signUpCalls, 0);
      });

      test('presidente e secretário com o mesmo número', () async {
        // São dois acessos, um por cargo: o mesmo número daria uma conta só, e
        // o secretário entraria como o presidente.
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(secretaryWhatsApp: _draft.presidentWhatsApp),
        );

        expect(
          (result.failureOrNull! as ValidationFailure).field,
          ClubDraftFields.secretaryWhatsApp,
        );
        expect(auth.signUpCalls, 0);
      });

      test('número igual escrito de outro jeito também é recusado', () async {
        // A máscara não pode fazer o mesmo número passar por dois.
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(secretaryWhatsApp: '69999990001'),
        );

        expect(result.failureOrNull, isA<ValidationFailure>());
        expect(auth.signUpCalls, 0);
      });

      test('presidente e secretário com o mesmo nome completo', () async {
        // O clube não tem dois associados com o mesmo nome: o segundo era
        // descartado pelo banco e o secretário ficava sem acesso.
        final auth = _Auth();
        final result = await _registerClub(_MockClubRepository(), auth)(
          _draft.copyWith(secretaryName: '  maria   SILVA '),
        );

        expect(
          (result.failureOrNull! as ValidationFailure).field,
          ClubDraftFields.secretaryName,
        );
        expect(auth.signUpCalls, 0);
      });
    });

    test(
      'guarda o CNPJ só com dígitos, para a máscara não duplicar clube',
      () async {
        final repository = repositoryOk();
        await _registerClub(repository, _Auth())(_draft);

        final captured =
            verify(
                  () => repository.register(
                    draft: captureAny(named: 'draft'),
                    slug: any(named: 'slug'),
                    presidentMemberName: any(named: 'presidentMemberName'),
                    secretaryMemberName: any(named: 'secretaryMemberName'),
                    secretaryLogin: any(named: 'secretaryLogin'),
                  ),
                ).captured.single
                as ClubDraft;

        expect(captured.cnpj, '12345678000195');
      },
    );

    test('número que já tem conta recusa o cadastro, sem tentar entrar', () async {
      // A senha inicial é o próprio WhatsApp, número que meio clube conhece.
      // Entrar na conta existente para "continuar o cadastro" abriria sessão
      // na conta de outra pessoa para quem digitasse o número dela.
      final auth = _Auth(signUpFails: true);
      final repository = _MockClubRepository();

      final result = await _registerClub(repository, auth)(_draft);

      expect(result.failureOrNull, isA<AccountTaken>());
      // Nenhuma sessão foi aberta, então não há o que desfazer.
      expect(auth.signOutCalls, 0);
      expect(auth.deleteCalls, 0);
      verifyNever(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      );
    });

    test('cadastro que falha desfaz a sessão recém-aberta', () async {
      // Sem isto sobra uma conta sem clube — e é dela que nasce a tela "esta
      // conta não está ligada a um clube", que apaga a conta.
      final auth = _Auth();
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
          presidentMemberName: any(named: 'presidentMemberName'),
          secretaryMemberName: any(named: 'secretaryMemberName'),
          secretaryLogin: any(named: 'secretaryLogin'),
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.failure(NetworkFailure()),
      );

      final result = await _registerClub(repository, auth)(_draft);

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(auth.signUpCalls, 1);
      // Apagar antes de sair: a exclusão precisa da sessão para se autorizar.
      expect(auth.deleteCalls, 1);
      expect(auth.signOutCalls, 1);
      // Não há conta de secretário a desfazer: ela nasce dentro da transação
      // do clube, e transação que falha não deixa nada para trás.
    });

    test('cadastro que dá certo mantém a sessão aberta', () async {
      final auth = _Auth();
      final result = await _registerClub(repositoryOk(), auth)(_draft);

      expect(result.isSuccess, isTrue);
      expect(auth.signOutCalls, 0);
      expect(auth.deleteCalls, 0);
    });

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

  group('nome curto para o cabeçalho', () {
    String short(String name) => _club.copyWith(name: name).shortName;

    test('tira o prefixo institucional, em qualquer das formas', () {
      expect(short('Lions Clube Ji-Paraná'), 'Ji-Paraná');
      expect(short('Lions Club Ji-Paraná'), 'Ji-Paraná');
      expect(short('LIONS CLUBE  Ji-Paraná'), 'Ji-Paraná');
      expect(short('Lions Ji-Paraná Centro'), 'Ji-Paraná Centro');
      expect(short('Lions Clube de Ji-Paraná'), 'Ji-Paraná');
      expect(short('Lions Clube do Cacoal'), 'Cacoal');
    });

    test('separador depois do prefixo não sobra', () {
      expect(short('Lions Clube - Ji-Paraná'), 'Ji-Paraná');
      expect(short('Lions Clube: Ji-Paraná'), 'Ji-Paraná');
    });

    test('nome sem prefixo, ou só o prefixo, volta como veio', () {
      expect(short('Ji-Paraná'), 'Ji-Paraná');
      expect(short('Lions Clube'), 'Lions Clube');
      expect(short('Lions'), 'Lions');
    });

    test('o nome por extenso continua intacto — é o que sai do app', () {
      expect(
        _club.copyWith(name: 'Lions Clube Ji-Paraná').name,
        'Lions Clube Ji-Paraná',
      );
    });
  });
}
