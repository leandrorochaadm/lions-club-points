import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_invite_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:mocktail/mocktail.dart';

class _MockClubRepository extends Mock implements ClubRepository {}

/// Porta de criação de conta, registrando o que foi pedido.
class _Auth {
  _Auth({this.signUpFails = false});

  /// O número já pertence a outra conta.
  final bool signUpFails;

  int signUpCalls = 0;
  String? login;
  String? password;

  Future<Result<void>> signUp({
    required String username,
    required String password,
  }) async {
    signUpCalls++;
    login = username;
    this.password = password;
    return signUpFails ? const Result<void>.failure(AccountTaken()) : const Result<void>.success(null);
  }
}

RegisterClub _registerClub(ClubRepository repository) => RegisterClub(repository, SlugGenerator());

AcceptInvite _acceptInvite(ClubRepository repository, _Auth auth) => AcceptInvite(repository, auth.signUp);

const _year = LionsYear(2026);

const _draft = ClubDraft(
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12.345.678/0001-95',
  address: 'Av. Marechal Rondon, 1000',
);

const _partnerInvite = PartnerInvite(
  code: 'LIONS-3F8PQR',
  role: ClubRole.secretary,
);

/// O rascunho do aceite, no caminho feliz: convite de parceiro, que já traz o
/// cargo.
const _signUp = InviteSignUp(
  code: 'LIONS-7K2MPX',
  fullName: 'Carlos Souza',
  whatsApp: '(69) 99999-0002',
  password: 'reuniao2026',
  confirmation: 'reuniao2026',
  kind: InviteKind.partner,
  role: ClubRole.secretary,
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
    registerFallbackValue(_signUp);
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
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.success(
          ClubRegistration(club: _club, partnerInvite: _partnerInvite),
        ),
      );
      return repository;
    }

    test('não cria conta nenhuma: quem cadastra já entrou pelo convite', () {
      // O construtor é a prova mais direta. Enquanto o cadastro criava a conta
      // do presidente, ele precisava de `signUp`, `signOut` e de uma terceira
      // chamada que apagava conta — e foi ela que apagou a de um usuário real.
      // Nenhuma delas tem mais lugar aqui.
      expect(
        RegisterClub(_MockClubRepository(), SlugGenerator()),
        isA<RegisterClub>(),
      );
    });

    test(
      'devolve o convite do outro cargo, emitido na mesma transação',
      () async {
        // Sem isto o fundador cairia no ranking sem nada para mandar ao
        // parceiro, e teria de descobrir sozinho que existe convite a copiar.
        final result = await _registerClub(repositoryOk())(_draft);

        expect(result.valueOrNull!.partnerInvite.code, 'LIONS-3F8PQR');
        expect(result.valueOrNull!.partnerInvite.role, ClubRole.secretary);
      },
    );

    test(
      'guarda o CNPJ só com dígitos, para a máscara não duplicar clube',
      () async {
        final repository = repositoryOk();
        await _registerClub(repository)(_draft);

        final captured =
            verify(
                  () => repository.register(
                    draft: captureAny(named: 'draft'),
                    slug: any(named: 'slug'),
                  ),
                ).captured.single
                as ClubDraft;

        expect(captured.cnpj, '12345678000195');
      },
    );

    test('normaliza a UF para maiúsculas', () async {
      final repository = repositoryOk();
      await _registerClub(repository)(_draft.copyWith(state: ' ro '));

      final captured =
          verify(
                () => repository.register(
                  draft: captureAny(named: 'draft'),
                  slug: any(named: 'slug'),
                ),
              ).captured.single
              as ClubDraft;

      expect(captured.state, 'RO');
    });

    test('UF inválida é recusada antes de chegar ao repositório', () async {
      // A coluna é `char(2)` sem lista fechada: um "XX" digitado por engano
      // entraria e só apareceria no relatório do distrito, meses depois.
      final repository = _MockClubRepository();
      final result = await _registerClub(repository)(
        _draft.copyWith(state: 'XX'),
      );

      final failure = result.failureOrNull;
      expect(failure, isA<ValidationFailure>());
      expect((failure! as ValidationFailure).field, ClubDraftFields.state);
      verifyNever(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
        ),
      );
    });

    test('UF válida em minúsculas passa', () async {
      // O caso que passa também é caso: sem ele, um `problem` que recusasse
      // tudo continuaria verde.
      expect(_draft.copyWith(state: 'ro').problem, isNull);
    });

    test('a falha do banco sobe tipada, sem virar sucesso', () async {
      final repository = _MockClubRepository();
      when(
        () => repository.register(
          draft: any(named: 'draft'),
          slug: any(named: 'slug'),
        ),
      ).thenAnswer(
        (_) async => const Result<ClubRegistration>.failure(InvalidInvite()),
      );

      final result = await _registerClub(repository)(_draft);
      expect(result.failureOrNull, isA<InvalidInvite>());
    });
  });

  group('aceite do convite', () {
    _MockClubRepository repositoryOk({
      InviteStatus status = InviteStatus.valid,
      InviteKind kind = InviteKind.partner,
      ClubRole? role = ClubRole.secretary,
      String? clubId = 'c1',
    }) {
      final repository = _MockClubRepository();
      when(() => repository.invitePreview(any())).thenAnswer(
        (_) async => Result<InvitePreview>.success(
          InvitePreview(status: status, kind: kind, role: role, clubId: clubId),
        ),
      );
      when(
        () => repository.acceptInvite(any()),
      ).thenAnswer((_) async => const Result<void>.success(null));
      return repository;
    }

    test('caminho feliz: confere, cria a conta e grava o vínculo', () async {
      final auth = _Auth();
      final repository = repositoryOk();

      final result = await _acceptInvite(repository, auth)(_signUp);

      expect(result.isSuccess, isTrue);
      // Convite de parceiro já sai vinculado: não há clube a cadastrar.
      expect(result.valueOrNull!.needsClub, isFalse);
      expect(auth.signUpCalls, 1);
      verify(() => repository.acceptInvite(any())).called(1);
    });

    test('o login é o WhatsApp só com dígitos', () async {
      // Cada um digita o número de um jeito; a máscara não pode fazer a mesma
      // pessoa ter duas contas.
      final auth = _Auth();
      await _acceptInvite(repositoryOk(), auth)(_signUp);

      expect(auth.login, '69999990002');
      // E a senha é a que ela escolheu — nunca o número.
      expect(auth.password, 'reuniao2026');
      expect(auth.password, isNot(auth.login));
    });

    test('convite de fundador ainda precisa do clube', () async {
      final result = await _acceptInvite(
        repositoryOk(kind: InviteKind.founder, role: null, clubId: null),
        _Auth(),
      )(_signUp.copyWith(kind: InviteKind.founder, role: ClubRole.president));

      expect(result.valueOrNull!.needsClub, isTrue);
    });

    for (final status in [
      InviteStatus.claimed,
      InviteStatus.claimedByMe,
      InviteStatus.expired,
      InviteStatus.unknown,
    ]) {
      test('convite $status não cria conta nenhuma', () async {
        // Vale para os **quatro**, e não só para `unknown`. Escrever a
        // condição como "diferente de desconhecido" já foi o caminho para
        // deixar passar o vencido — e uma conta nasceria para um convite que
        // a pessoa não pode usar.
        final auth = _Auth();
        final repository = repositoryOk(status: status);

        final result = await _acceptInvite(repository, auth)(_signUp);

        expect(result.failureOrNull, isA<InvalidInvite>());
        expect(auth.signUpCalls, 0);
        verifyNever(() => repository.acceptInvite(any()));
      });
    }

    test('a prévia vem antes do signUp, e a falha dela o impede', () async {
      final auth = _Auth();
      final repository = _MockClubRepository();
      when(() => repository.invitePreview(any())).thenAnswer(
        (_) async => const Result<InvitePreview>.failure(NetworkFailure()),
      );

      final result = await _acceptInvite(repository, auth)(_signUp);

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(auth.signUpCalls, 0);
    });

    test('em convite de parceiro, o cargo vem do convite', () async {
      // O que o aplicativo mandar é descartado. O banco faz o mesmo; isto é o
      // espelho em Dart, para que a tela nunca acredite ter escolhido algo que
      // não escolheu.
      final repository = repositoryOk(role: ClubRole.president);
      await _acceptInvite(repository, _Auth())(
        _signUp.copyWith(role: ClubRole.secretary),
      );

      final captured = verify(() => repository.acceptInvite(captureAny())).captured.single as InviteSignUp;
      expect(captured.role, ClubRole.president);
    });

    test('número já usado recusa antes de gastar o convite', () async {
      final auth = _Auth(signUpFails: true);
      final repository = repositoryOk();

      final result = await _acceptInvite(repository, auth)(_signUp);

      expect(result.failureOrNull, isA<AccountTaken>());
      verifyNever(() => repository.acceptInvite(any()));
    });

    test('aceite que falha depois do signUp não desfaz nada', () async {
      // **A decisão central.** A conta fica: é legítima, com senha conhecida
      // pelo dono, e o convite continua não reivindicado. A pessoa entra de
      // novo, abre o mesmo link e retoma. A máquina de desfazer que existia
      // aqui é o que apagou a conta de um usuário real.
      final auth = _Auth();
      final repository = repositoryOk();
      when(
        () => repository.acceptInvite(any()),
      ).thenAnswer((_) async => const Result<void>.failure(InvalidInvite()));

      final result = await _acceptInvite(repository, auth)(_signUp);

      expect(result.failureOrNull, isA<InvalidInvite>());
      expect(auth.signUpCalls, 1);
    });

    group('recusa antes de qualquer conta nascer', () {
      Future<ValidationFailure?> problema(InviteSignUp draft) async {
        final auth = _Auth();
        final repository = _MockClubRepository();
        final result = await _acceptInvite(repository, auth)(draft);
        expect(auth.signUpCalls, 0);
        verifyNever(() => repository.invitePreview(any()));
        return result.failureOrNull as ValidationFailure?;
      }

      test('sem código', () async {
        final failure = await problema(_signUp.copyWith(code: '  '));
        expect(failure!.field, InviteSignUpFields.code);
      });

      test('nome sem sobrenome', () async {
        // O banco guarda nome e sobrenome separados, e sem os dois o associado
        // não é criado — a pessoa ficaria com conta e sem vínculo.
        final failure = await problema(_signUp.copyWith(fullName: 'Carlos'));
        expect(failure!.field, InviteSignUpFields.fullName);
        expect(failure.message, S.needsFullName);
      });

      test('WhatsApp incompleto', () async {
        final failure = await problema(_signUp.copyWith(whatsApp: '(69) 9999'));
        expect(failure!.field, InviteSignUpFields.whatsApp);
      });

      test('senha que é o próprio número', () async {
        // A política já proíbe; este caso garante que ela é consultada.
        final failure = await problema(
          _signUp.copyWith(
            password: '69999990002',
            confirmation: '69999990002',
          ),
        );
        expect(failure!.field, InviteSignUpFields.password);
      });

      test('confirmação diferente da senha', () async {
        // Digitada às cegas: errar aqui trancaria a pessoa para fora, e não há
        // recuperação por e-mail neste sistema.
        final failure = await problema(
          _signUp.copyWith(confirmation: 'reuniao2025'),
        );
        expect(failure!.field, InviteSignUpFields.confirmation);
      });

      test('convite de fundador sem cargo escolhido', () async {
        final failure = await problema(
          _signUp.copyWith(kind: InviteKind.founder, role: null),
        );
        expect(failure!.field, InviteSignUpFields.role);
      });
    });

    test('convite de parceiro não exige cargo no rascunho', () async {
      // O cargo vem do convite: exigi-lo aqui recusaria um aceite válido.
      expect(_signUp.copyWith(role: null).problem, isNull);
    });
  });

  group('estado do convite pendente', () {
    final agora = DateTime(2026, 7, 31, 12);

    test('emitido e no prazo está pendente', () {
      final invite = _partnerInvite.copyWith(
        expiresAt: agora.add(const Duration(days: 7)),
      );
      expect(invite.isPending(agora), isTrue);
      expect(invite.isExpired(agora), isFalse);
    });

    test('passado o prazo, vence', () {
      // A distinção importa na tela: vencido pede "emita outro", e não
      // "aguardando o aceite" — que seria falso, porque ninguém mais consegue
      // aceitá-lo.
      final invite = _partnerInvite.copyWith(
        expiresAt: agora.subtract(const Duration(minutes: 1)),
      );
      expect(invite.isExpired(agora), isTrue);
      expect(invite.isPending(agora), isFalse);
    });

    test('já aceito não é pendente nem vencido', () {
      final invite = _partnerInvite.copyWith(
        expiresAt: agora.subtract(const Duration(days: 1)),
        claimedAt: agora.subtract(const Duration(days: 2)),
      );
      expect(invite.isPending(agora), isFalse);
      expect(invite.isExpired(agora), isFalse);
    });

    test('sem prazo, nunca vence', () {
      expect(_partnerInvite.isPending(agora), isTrue);
    });
  });

  group('prévia do convite', () {
    test('só o estado válido monta o formulário', () {
      for (final status in InviteStatus.values) {
        final preview = InvitePreview(status: status, kind: InviteKind.founder);
        expect(preview.canSignUp, status == InviteStatus.valid);
      }
    });

    test('convite de fundador sem clube ainda precisa cadastrá-lo', () {
      // É o que decide para onde o botão "Continuar" leva. Sem este campo, a
      // tela mandaria de volta ao cadastro alguém que já tem clube.
      const preview = InvitePreview(
        status: InviteStatus.claimedByMe,
        kind: InviteKind.founder,
      );
      expect(preview.needsClub, isTrue);
    });

    test('convite de fundador que já fundou não volta ao cadastro', () {
      const preview = InvitePreview(
        status: InviteStatus.claimedByMe,
        kind: InviteKind.founder,
        clubId: 'c1',
      );
      expect(preview.needsClub, isFalse);
    });

    test('convite de parceiro nunca cadastra clube', () {
      const preview = InvitePreview(
        status: InviteStatus.claimedByMe,
        kind: InviteKind.partner,
        clubId: 'c1',
      );
      expect(preview.needsClub, isFalse);
    });

    test('só o fundador não aceito escolhe o próprio cargo', () {
      const founder = InvitePreview(
        status: InviteStatus.valid,
        kind: InviteKind.founder,
      );
      const partner = InvitePreview(
        status: InviteStatus.valid,
        kind: InviteKind.partner,
        role: ClubRole.president,
      );
      expect(founder.choosesOwnRole, isTrue);
      expect(partner.choosesOwnRole, isFalse);
    });

    test('estado desconhecido do banco cai em desconhecido', () {
      // Diante de algo que não se entende, a tela recusa. O contrário deixaria
      // passar um formulário sobre um convite que ninguém confirmou.
      expect(InviteStatus.fromValue('coisa_nova'), InviteStatus.unknown);
      expect(InviteStatus.fromValue(null), InviteStatus.unknown);
    });
  });

  group('mensagem do convite', () {
    // A mensagem traz a data do prazo, e `Fmt` usa locale fixo `pt_BR` — que o
    // `intl` só conhece depois de carregado.
    setUpAll(() => initializeDateFormatting(Fmt.locale));

    const build = BuildInviteMessage();

    String mensagem({DateTime? expiresAt}) => build(
      role: ClubRole.secretary,
      clubName: 'Lions Clube de Ji-Paraná',
      link: 'https://lionspontos.com.br/criar-conta?convite=LIONS-3F8PQR',
      expiresAt: expiresAt ?? DateTime(2026, 8, 9),
    );

    test('o link fica sozinho na linha, sem ponto final', () {
      // É o que garante que o WhatsApp o transforme em algo tocável.
      final linha = mensagem().split('\n').firstWhere((l) => l.contains('criar-conta'));
      expect(
        linha,
        'https://lionspontos.com.br/criar-conta?convite=LIONS-3F8PQR',
      );
    });

    test('não menciona senha nenhuma', () {
      // Quem aceita escolhe a dele. Falar em senha faria a pessoa procurar por
      // uma que não existe — é a diferença para a mensagem da redefinição.
      expect(mensagem().toLowerCase(), isNot(contains('senha:')));
      expect(mensagem().toLowerCase(), isNot(contains('usuário:')));
    });

    test('diz o cargo e o clube', () {
      expect(mensagem(), contains('o secretário'));
      expect(mensagem(), contains('Lions Clube de Ji-Paraná'));
    });

    test('explica que só duas pessoas entram com senha', () {
      // Sem isto, quem recebe imagina que precisa arranjar senha para os 50
      // associados.
      expect(mensagem(), contains('não precisam de senha'));
    });

    test('avisa que o cargo fica fora do ranking, e por quê', () {
      // Sem o aviso, a pessoa procura o próprio nome no ranking, não acha, e
      // lê como defeito. Sem o motivo junto, lê como desconfiança.
      expect(mensagem(), contains('no cargo de secretário'));
      expect(mensagem(), contains('não aparece no ranking e não soma pontos'));
      expect(mensagem(), contains('Não é desconfiança'));
      expect(mensagem(), contains('volta a pontuar'));
    });

    test('o prazo vai como data, e não como "sete dias"', () {
      // A mensagem é lida no WhatsApp horas ou dias depois, longe de qualquer
      // tela: um prazo relativo não diz a partir de quando conta.
      expect(mensagem(), contains('09/08/2026'));
      expect(mensagem(), isNot(contains('sete dias')));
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
