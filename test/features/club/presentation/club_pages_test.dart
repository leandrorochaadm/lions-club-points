import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/club/presentation/widgets/club_menu.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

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

/// Registra a concessão de acesso, para o teste conferir o que foi pedido.
class _SpyAccessRepository implements ClubAccessRepository {
  ({ClubRole role, String memberId, String authUserId})? granted;
  ClubRole? resetFor;
  ({String accessId, String memberId, String authUserId})? transferred;

  /// Quando preenchido, `grant`/`resetAccess`/`transfer` devolvem esta falha
  /// em vez de sucesso.
  Failure? failWith;

  int issued = 0;
  int revoked = 0;

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite() async {
    issued++;
    final failure = failWith;
    if (failure != null) return Result<PartnerInvite>.failure(failure);
    return const Result<PartnerInvite>.success(_partnerInvite);
  }

  @override
  Future<Result<void>> revokePartnerInvite() async {
    revoked++;
    final failure = failWith;
    if (failure != null) return Result<void>.failure(failure);
    return const Result<void>.success(null);
  }

  @override
  Future<Result<String>> resetAccess(ClubRole role) async {
    resetFor = role;
    final failure = failWith;
    if (failure != null) return Result<String>.failure(failure);
    return const Result<String>.success('69999990002');
  }

  @override
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) async {
    transferred = (
      accessId: accessId,
      memberId: memberId,
      authUserId: authUserId,
    );
    final failure = failWith;
    if (failure != null) return Result<void>.failure(failure);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

const _partnerInvite = PartnerInvite(
  code: 'LIONS-3F8PQR',
  role: ClubRole.secretary,
);

/// Caso de uso que sempre falha com o CNPJ já cadastrado.
class _DuplicateRegisterClub implements ClubRepository {
  int calls = 0;
  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async {
    calls++;
    return const Result<ClubRegistration>.failure(
      Duplicate(
        'Este clube já está na plataforma. Procure quem tem o acesso '
        'dentro do próprio clube.',
        field: 'cnpj',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Caso de uso de cadastro que sempre dá certo, com o [registered] combinado.
class _SuccessRegisterClub implements ClubRepository {
  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async => const Result<ClubRegistration>.success(
    ClubRegistration(club: _club, partnerInvite: _partnerInvite),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Sempre falha com uma falha sem campo — o caso da faixa genérica.
class _NetworkFailRegisterClub implements ClubRepository {
  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async => const Result<ClubRegistration>.failure(NetworkFailure());

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Preenche o formulário do cadastro. [trocas] substitui campos específicos,
/// para o teste variar só o que está afirmando.
Future<void> _fillClubForm(
  WidgetTester tester, {
  Map<Key, String> trocas = const {},
}) async {
  const keys = [
    RegisterClubKeys.nameField,
    RegisterClubKeys.cnpjField,
    RegisterClubKeys.cityField,
    RegisterClubKeys.stateField,
    RegisterClubKeys.divisionField,
    RegisterClubKeys.districtField,
    RegisterClubKeys.addressField,
  ];
  const values = [
    'Lions Clube de Ji-Paraná',
    '12345678000195',
    'Ji-Paraná',
    'RO',
    'A',
    'LD-4',
    'Av. Marechal Rondon, 1000',
  ];
  for (var i = 0; i < values.length; i++) {
    await tester.enterText(find.byKey(keys[i]), trocas[keys[i]] ?? values[i]);
  }
  await tester.pump();
}

/// Localiza o botão de envio dentro de uma `SubmitBar` pela sua [key].
Finder _submitButtonOf(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(ElevatedButton));

void main() {
  group('validação de forma dos campos', () {
    test('CNPJ com dígito verificador errado é recusado', () {
      expect(Validators.cnpj('12345678000100'), isNotNull);
      expect(Validators.cnpj('12345678000195'), isNull);
    });

    test('CNPJ com todos os dígitos iguais é recusado', () {
      expect(Validators.cnpj('11111111111111'), isNotNull);
    });

    test('a máscara não atrapalha a validação', () {
      expect(Validators.cnpj('12.345.678/0001-95'), isNull);
    });

    test('telefone precisa de DDD', () {
      expect(Validators.whatsApp('999990001'), isNotNull);
      expect(Validators.whatsApp('(69) 99999-0001'), isNull);
    });

    test('DDD inexistente é recusado', () {
      expect(Validators.whatsApp('(09) 99999-0001'), isNotNull);
      expect(Validators.whatsApp('(10) 99999-0001'), isNotNull);
      expect(Validators.whatsApp('(11) 99999-0001'), isNull);
    });

    test('celular de nove dígitos precisa começar com 9', () {
      expect(Validators.whatsApp('69899990001'), isNotNull);
      // Fixo de oito dígitos continua aceito.
      expect(Validators.whatsApp('6933330001'), isNull);
    });
  });

  group('máscaras de digitação', () {
    /// Digita [value] tecla por tecla pelo caminho do próprio formatter e
    /// devolve o texto final. Entrar com o texto de uma vez esconderia erro de
    /// formatação progressiva, que é justamente onde a máscara falha.
    String typed(TextInputFormatter mask, String value) {
      var current = TextEditingValue.empty;
      for (final char in value.split('')) {
        current = mask.formatEditUpdate(
          current,
          TextEditingValue(
            text: current.text + char,
            selection: TextSelection.collapsed(offset: current.text.length + 1),
          ),
        );
      }
      return current.text;
    }

    test('CNPJ ganha pontos, barra e traço na digitação', () {
      expect(typed(Masks.cnpj, '12345678000195'), '12.345.678/0001-95');
    });

    test('CNPJ não passa de quatorze dígitos', () {
      expect(typed(Masks.cnpj, '123456780001959999'), '12.345.678/0001-95');
    });

    test('telefone abre com o DDD entre parênteses', () {
      expect(typed(Masks.phone, ''), '');
      // Fecha o parêntese e o espaço assim que o DDD está completo.
      expect(typed(Masks.phone, '69'), '(69) ');
      expect(typed(Masks.phone, '6933330001'), '(69) 3333-0001');
      expect(typed(Masks.phone, '69999990001'), '(69) 99999-0001');
    });

    test('telefone não passa de onze dígitos', () {
      expect(typed(Masks.phone, '699999900019999'), '(69) 99999-0001');
    });

    test('backspace sobre o separador apaga o dígito antes dele', () {
      final mask = Masks.phone;
      // `(69) ` com o cursor no fim: o backspace tira o espaço, e a máscara
      // precisa entender isso como "apagar o 9" — do contrário o separador
      // volta e a tecla parece não funcionar.
      final result = mask.formatEditUpdate(
        const TextEditingValue(
          text: '(69) ',
          selection: TextSelection.collapsed(offset: 5),
        ),
        const TextEditingValue(
          text: '(69)',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(result.text, '(6');
    });

    test('apagar no meio do CNPJ mantém o cursor no lugar', () {
      final mask = Masks.cnpj;
      // `12.345.678/0001-95` com o cursor depois do `5` do primeiro grupo.
      final result = mask.formatEditUpdate(
        const TextEditingValue(
          text: '12.345.678/0001-95',
          selection: TextSelection.collapsed(offset: 6),
        ),
        const TextEditingValue(
          text: '12.34.678/0001-95',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(result.text, '12.346.780/0019-5');
      expect(result.selection.baseOffset, 5);
    });
  });

  group('cadastro do clube', () {
    testWidgets('campo em branco impede o envio e mostra a mensagem', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const RegisterClubPage(),
        // Sem convite em mãos a tela mostra o portão, e nenhum campo é
        // montado — o que este teste afirma é sobre o formulário.
        container: ProviderContainer(
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => const FounderInvite(pending: true),
            ),
          ],
        ),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
      await tester.pumpAndSettle();

      expect(find.text('Preencha este campo.'), findsWidgets);
    });

    testWidgets(
      'CNPJ já cadastrado aponta o campo, sem revelar quem tem acesso',
      (tester) async {
        final repo = _DuplicateRegisterClub();
        await pumpApp(
          tester,
          const RegisterClubPage(),
          container: ProviderContainer(
            overrides: [
              founderInviteProvider.overrideWith(
                (ref) async => const FounderInvite(pending: true),
              ),
              registerClubProvider.overrideWithValue(
                RegisterClub(repo, SlugGenerator()),
              ),
            ],
          ),
          size: const Size(360, 2400),
        );
        await tester.pumpAndSettle();

        await _fillClubForm(tester);
        await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
        await tester.pumpAndSettle();

        // O usecase chegou ao repositório: a conta foi criada antes.
        expect(repo.calls, 1);
        expect(
          find.textContaining('Este clube já está na plataforma'),
          findsWidgets,
        );
        // A mensagem não diz quem administra o clube.
        expect(find.textContaining('presidente atual'), findsNothing);
      },
    );

    testWidgets('o aviso do CNPJ sai assim que a pessoa corrige o número', (
      tester,
    ) async {
      // Preso até o próximo envio, o aviso acusa de errado o que já foi
      // corrigido — e a pessoa fica procurando erro onde não há mais.
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => const FounderInvite(pending: true),
            ),
            registerClubProvider.overrideWithValue(
              RegisterClub(_DuplicateRegisterClub(), SlugGenerator()),
            ),
          ],
        ),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      await _fillClubForm(tester);
      await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Este clube já está na plataforma'),
        findsWidgets,
      );

      await tester.enterText(
        find.byKey(RegisterClubKeys.cnpjField),
        '11222333000181',
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Este clube já está na plataforma'),
        findsNothing,
      );
    });

    testWidgets('falha sem campo aponta faixa genérica, não o CNPJ', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => const FounderInvite(pending: true),
            ),
            registerClubProvider.overrideWithValue(
              RegisterClub(_NetworkFailRegisterClub(), SlugGenerator()),
            ),
          ],
        ),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      await _fillClubForm(tester);
      await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('a tela não pede mais nome nem WhatsApp de ninguém', (
      tester,
    ) async {
      // Quem preenche já se identificou ao aceitar o convite: nome, número e
      // cargo estão na linha dele, e é de lá que o banco os lê. Pedir de novo
      // era o que permitia cadastrar um clube em nome de terceiros.
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => const FounderInvite(pending: true),
            ),
            registerClubProvider.overrideWithValue(
              RegisterClub(_DuplicateRegisterClub(), SlugGenerator()),
            ),
          ],
        ),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.presidentSection), findsNothing);
      expect(find.text(S.secretarySection), findsNothing);
      // Sete campos, todos do clube.
      expect(find.byType(TextFormField), findsNWidgets(7));
    });

    testWidgets('UF que não existe é recusada no campo dela', (tester) async {
      // A coluna é `char(2)` sem lista fechada: um "XX" digitado por engano
      // entraria e só apareceria no relatório do distrito, meses depois.
      final repo = _DuplicateRegisterClub();
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => const FounderInvite(pending: true),
            ),
            registerClubProvider.overrideWithValue(
              RegisterClub(repo, SlugGenerator()),
            ),
          ],
        ),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      await _fillClubForm(tester, trocas: {RegisterClubKeys.stateField: 'XX'});
      await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
      await tester.pumpAndSettle();

      expect(find.text(S.invalidState), findsOneWidget);
      // Nada foi enviado.
      expect(repo.calls, 0);
    });

    testWidgets('sucesso entrega o convite do outro cargo antes de sair', (
      tester,
    ) async {
      // Sem esta parada o fundador cai no ranking e não descobre sozinho que
      // existe um convite a copiar e mandar.
      final container = ProviderContainer(
        overrides: [
          founderInviteProvider.overrideWith(
            (ref) async => const FounderInvite(pending: true),
          ),
          registerClubProvider.overrideWithValue(
            RegisterClub(_SuccessRegisterClub(), SlugGenerator()),
          ),
        ],
      );
      await pumpAppWithRouter(
        tester,
        const RegisterClubPage(),
        container: container,
        destinations: const [Routes.club],
      );
      await tester.pumpAndSettle();

      await _fillClubForm(tester);
      await tester.tap(_submitButtonOf(RegisterClubKeys.submitBar));
      await tester.pumpAndSettle();

      expect(find.text(S.inviteCreatedTitle('secretário')), findsOneWidget);
      // O link inteiro, e não só o código: é ele que vai para o WhatsApp.
      expect(find.textContaining('LIONS-3F8PQR'), findsOneWidget);
      // **Nenhuma credencial**: quem aceita escolhe a própria senha.
      expect(find.text(S.password), findsNothing);
      // O fundador acabou de usar o convite dele, que segue no WhatsApp e é
      // parecido com este. Sem o aviso, reencaminhar o próprio link é o
      // caminho mais curto — e foi o que deixou um secretário sem acesso.
      expect(find.text(S.inviteIsPersonal), findsOneWidget);

      await tester.tap(find.byKey(InviteCreatedDialogKeys.laterButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: ${Routes.club}'), findsOneWidget);
    });
  });

  group('quem tem acesso', () {
    testWidgets('erro ao carregar o clube oferece tentar de novo', (
      tester,
    ) async {
      final container = ProviderContainer(
        // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
        // `pumpAndSettle` nunca assenta.
        retry: (count, error) => null,
        overrides: [
          currentClubProvider.overrideWith(
            (ref) async => throw const NetworkFailure(),
          ),
        ],
      );

      await pumpApp(tester, const AccessesPage(), container: container);
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      // O retry invalida e tenta de novo — a falha persiste, mas o botão não
      // quebra a tela: a mensagem de erro continua visível.
      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('erro ao carregar os acessos oferece tentar de novo', (
      tester,
    ) async {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          clubAccessesProvider(
            'c1',
          ).overrideWith((ref) async => throw const NetworkFailure()),
          clubMembersProvider('c1').overrideWith((ref) async => const []),
        ],
      );

      await pumpApp(tester, const AccessesPage(), container: container);
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('mostra a conta de quem já tem acesso', (tester) async {
      final container = ProviderContainer(
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          clubAccessesProvider('c1').overrideWith(
            (ref) async => const [
              ClubAccess(
                id: 'ac1',
                clubId: 'c1',
                role: ClubRole.secretary,
                memberId: 'm2',
                memberName: 'Carlos Souza',
                authUserId: 'u2',
                identity: 'carlos@gmail.com',
              ),
            ],
          ),
          clubMembersProvider('c1').overrideWith((ref) async => const []),
        ],
      );

      await pumpApp(tester, const AccessesPage(), container: container);
      await tester.pumpAndSettle();

      expect(find.text('carlos@gmail.com'), findsOneWidget);
    });

    testWidgets('o aviso de saída do ranking aparece antes de confirmar', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          clubAccessesProvider('c1').overrideWith(
            (ref) async => const [
              ClubAccess(
                id: 'ac1',
                clubId: 'c1',
                role: ClubRole.secretary,
                memberId: 'm2',
                memberName: 'Carlos Souza',
                authUserId: 'u2',
              ),
            ],
          ),
          clubMembersProvider('c1').overrideWith(
            (ref) async => const [
              Member(
                id: 'm1',
                clubId: 'c1',
                firstName: 'Ana',
                lastName: 'Costa',
              ),
            ],
          ),
        ],
      );

      await pumpApp(tester, const AccessesPage(), container: container);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AccessesKeys.moreMenu(ClubRole.secretary)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(AccessesKeys.changeOption(ClubRole.secretary)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AccessesKeys.memberOption('m1')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('sai do ranking e não concorre ao prêmio'),
        findsOneWidget,
      );
      expect(
        find.textContaining('presenças dele continuam sendo registradas'),
        findsOneWidget,
      );
      expect(find.text('Confirmar'), findsOneWidget);
    });
  });

  group('trocar a pessoa do cargo', () {
    ProviderContainer container(_SpyAccessRepository accesses) => ProviderContainer(
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        clubAccessRepositoryProvider.overrideWithValue(accesses),
        clubAccessesProvider('c1').overrideWith(
          (ref) async => const [
            ClubAccess(
              id: 'ac1',
              clubId: 'c1',
              role: ClubRole.secretary,
              memberId: 'm2',
              memberName: 'Carlos Souza',
              authUserId: 'u2',
            ),
          ],
        ),
        clubMembersProvider('c1').overrideWith(
          (ref) async => const [
            Member(
              id: 'm1',
              clubId: 'c1',
              firstName: 'Ana',
              lastName: 'Costa',
            ),
          ],
        ),
      ],
    );

    Future<void> startChange(WidgetTester tester) async {
      await tester.tap(find.byKey(AccessesKeys.moreMenu(ClubRole.secretary)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(AccessesKeys.changeOption(ClubRole.secretary)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AccessesKeys.memberOption('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
    }

    testWidgets('confirmado, transfere o acesso para o novo associado', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await startChange(tester);

      expect(accesses.transferred?.accessId, 'ac1');
      expect(accesses.transferred?.memberId, 'm1');
    });

    testWidgets('falha na transferência mostra a mensagem da falha', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository()..failWith = const NetworkFailure();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await startChange(tester);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('convite do outro dirigente', () {
    ProviderContainer container(
      _SpyAccessRepository accesses, {
      PartnerInvite? invite,
    }) => ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 7, 31)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubAccessRepositoryProvider.overrideWithValue(accesses),
        clubAccessesProvider('c1').overrideWith((ref) async => const []),
        clubMembersProvider('c1').overrideWith((ref) async => const []),
        partnerInviteProvider.overrideWith((ref) async => invite),
      ],
    );

    testWidgets('cargo vago não oferece mais criar acesso na hora', (
      tester,
    ) async {
      // O caminho antigo criava a conta aqui, com o WhatsApp da pessoa como
      // senha, e obrigava o presidente a comunicar uma credencial que meio
      // clube já conhecia. Sem este caso, o botão voltaria em silêncio.
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(_SpyAccessRepository()),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(AccessesKeys.grantButton(ClubRole.president)),
        findsNothing,
      );
      expect(find.byKey(AccessesKeys.whatsAppField), findsNothing);
    });

    testWidgets('sem convite emitido, oferece convidar', (tester) async {
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(_SpyAccessRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.partnerInviteNone), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.issueButton), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.copyButton), findsNothing);
    });

    testWidgets('convite pendente oferece copiar e cancelar', (tester) async {
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(
          _SpyAccessRepository(),
          invite: _partnerInvite.copyWith(expiresAt: DateTime(2026, 8, 7)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.partnerInvitePending), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.copyButton), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.revokeButton), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.issueButton), findsNothing);
      // Junto do botão de copiar, e não em outra tela: é aqui que o dirigente
      // escolhe entre copiar este link e encaminhar o convite que ele mesmo
      // usou — o erro que deixou um secretário sem acesso.
      expect(find.text(S.inviteIsPersonal), findsOneWidget);
    });

    testWidgets('sem convite pendente não avisa sobre link alheio', (
      tester,
    ) async {
      // Não há link a copiar, logo não há confusão possível: o aviso viraria
      // ruído fixo na tela de acessos.
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(_SpyAccessRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.inviteIsPersonal), findsNothing);
    });

    testWidgets('convite vencido pede outro, em vez de dizer que aguarda', (
      tester,
    ) async {
      // "Aguardando o aceite" seria falso: ninguém mais consegue aceitá-lo.
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(
          _SpyAccessRepository(),
          invite: _partnerInvite.copyWith(expiresAt: DateTime(2026, 7, 1)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.partnerInviteExpired), findsOneWidget);
      expect(find.byKey(PartnerInviteKeys.issueButton), findsOneWidget);
      // Vencido não tem link a copiar: avisar sobre confundir dois links aqui
      // falaria de uma escolha que a tela não está oferecendo.
      expect(find.text(S.inviteIsPersonal), findsNothing);
    });

    testWidgets('copiar leva a mensagem, com o link, para a transferência', (
      tester,
    ) async {
      final copiado = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiado.add(((call.arguments as Map)['text'] as String?) ?? '');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(
          _SpyAccessRepository(),
          invite: _partnerInvite.copyWith(expiresAt: DateTime(2026, 8, 7)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(PartnerInviteKeys.copyButton));
      await tester.pumpAndSettle();

      expect(copiado.single, contains('LIONS-3F8PQR'));
      expect(copiado.single, contains('criar-conta'));
      // **Nenhuma credencial na mensagem**: quem aceita escolhe a senha dele.
      expect(copiado.single.toLowerCase(), isNot(contains('senha:')));
    });

    testWidgets('emitir chama o repositório e recarrega o cartão', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(PartnerInviteKeys.issueButton));
      await tester.pumpAndSettle();

      expect(accesses.issued, 1);
    });

    testWidgets('cancelar pede confirmação antes de invalidar o código', (
      tester,
    ) async {
      // O código deixa de servir na hora: é a saída para quando o link vai
      // parar na conversa errada, e não é ação para acontecer por engano.
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(
          accesses,
          invite: _partnerInvite.copyWith(expiresAt: DateTime(2026, 8, 7)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(PartnerInviteKeys.revokeButton));
      await tester.pumpAndSettle();
      expect(accesses.revoked, 0);

      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();
      expect(accesses.revoked, 1);
    });

    testWidgets('falha ao emitir mostra a mensagem da falha', (tester) async {
      final accesses = _SpyAccessRepository()..failWith = const PermissionDenied();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(PartnerInviteKeys.issueButton));
      await tester.pumpAndSettle();

      expect(find.text(const PermissionDenied().message), findsOneWidget);
    });
  });

  group('devolver o acesso a quem perdeu a senha', () {
    ProviderContainer container(_SpyAccessRepository accesses) => ProviderContainer(
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        clubAccessRepositoryProvider.overrideWithValue(accesses),
        clubAccessesProvider('c1').overrideWith(
          (ref) async => const [
            ClubAccess(
              id: 'ac1',
              clubId: 'c1',
              role: ClubRole.secretary,
              memberId: 'm2',
              memberName: 'Carlos Souza',
              authUserId: 'u2',
            ),
          ],
        ),
        clubMembersProvider('c1').overrideWith((ref) async => const []),
      ],
    );

    Future<void> abrirMenu(WidgetTester tester) async {
      await tester.tap(find.byKey(AccessesKeys.moreMenu(ClubRole.secretary)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(AccessesKeys.resetOption(ClubRole.secretary)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('explica o que vai acontecer antes de confirmar', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);

      expect(find.text('Devolver o acesso a Carlos Souza?'), findsOneWidget);
      expect(
        find.textContaining('A senha volta a ser o WhatsApp'),
        findsOneWidget,
      );
      expect(
        find.textContaining('A senha atual deixa de funcionar'),
        findsOneWidget,
      );
      // Nada acontece sem o segundo toque.
      expect(accesses.resetFor, isNull);
    });

    testWidgets('voltar não devolve acesso nenhum', (tester) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(accesses.resetFor, isNull);
    });

    testWidgets('confirmado, devolve e oferece a mensagem para o WhatsApp', (
      tester,
    ) async {
      // O presidente sai daqui com o texto pronto: o sistema não avisa
      // ninguém, e sem isso ele teria de explicar por conta própria.
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(accesses.resetFor, ClubRole.secretary);
      expect(find.text('Carlos já pode entrar'), findsOneWidget);
      expect(find.byKey(AccessCreatedDialogKeys.copyButton), findsOneWidget);
    });

    testWidgets('falha ao devolver o acesso mostra a mensagem da falha', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository()..failWith = const NetworkFailure();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('encerrar o ano', () {
    ProviderContainer container({
      YearStatus? status,
      List<MemberScore> scores = const [
        MemberScore(
          memberId: 'm1',
          fullName: 'Maria Silva',
          points: 120,
          participations: 12,
        ),
      ],
    }) => ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubRankingProvider('c1', _year).overrideWith(
          (ref) async => Ranking.from(
            year: _year,
            scores: scores,
            status: status ?? YearStatus.open(_year),
            hasActivity: true,
          ),
        ),
      ],
    );

    testWidgets('erro ao carregar o clube oferece tentar de novo', (
      tester,
    ) async {
      final errorContainer = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith(
            (ref) async => throw const NetworkFailure(),
          ),
        ],
      );

      await pumpApp(tester, const CloseYearPage(), container: errorContainer);
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('erro ao carregar o ranking oferece tentar de novo', (
      tester,
    ) async {
      final errorContainer = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith((ref) async => _club),
          clubRankingProvider(
            'c1',
            _year,
          ).overrideWith((ref) async => throw const NetworkFailure()),
        ],
      );

      await pumpApp(tester, const CloseYearPage(), container: errorContainer);
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('mostra o associado mais atuante e o que o encerramento faz', (
      tester,
    ) async {
      await pumpApp(tester, const CloseYearPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.text('Associado mais atuante'), findsOneWidget);
      expect(find.text('Maria Silva'), findsOneWidget);
      expect(find.text('120 pontos · 12 participações'), findsOneWidget);
      expect(
        find.textContaining('será preciso falar com o administrador'),
        findsOneWidget,
      );
    });

    testWidgets('mostra os dois quando há empate na liderança', (tester) async {
      await pumpApp(
        tester,
        const CloseYearPage(),
        container: container(
          scores: const [
            MemberScore(
              memberId: 'm1',
              fullName: 'Maria Silva',
              points: 120,
              participations: 12,
            ),
            MemberScore(
              memberId: 'm2',
              fullName: 'Ana Costa',
              points: 120,
              participations: 12,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Silva'), findsOneWidget);
      expect(find.text('Ana Costa'), findsOneWidget);
    });

    testWidgets('ninguém pontuou ainda no ano', (tester) async {
      await pumpApp(
        tester,
        const CloseYearPage(),
        container: container(
          scores: const [
            MemberScore(
              memberId: 'm1',
              fullName: 'Maria Silva',
              points: 0,
              participations: 0,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ninguém pontuou neste ano.'), findsOneWidget);
    });

    testWidgets('ano já encerrado não pode ser encerrado de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const CloseYearPage(),
        container: container(
          status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ano encerrado'), findsOneWidget);
    });

    testWidgets('voltar no segundo toque não encerra o ano', (tester) async {
      await pumpApp(tester, const CloseYearPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(_submitButtonOf(CloseYearKeys.submitBar));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      // A confirmação some e a tela continua igual, sem faixa de erro.
      expect(find.text('Encerrar o ano'), findsOneWidget);
    });

    testWidgets('confirmado, encerra o ano e sai da tela', (tester) async {
      final succeedingContainer = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith((ref) async => _club),
          clubRankingProvider('c1', _year).overrideWith(
            (ref) async => Ranking.from(
              year: _year,
              scores: const [
                MemberScore(
                  memberId: 'm1',
                  fullName: 'Maria Silva',
                  points: 120,
                  participations: 12,
                ),
              ],
              status: YearStatus.open(_year),
              hasActivity: true,
            ),
          ),
          closeYearProvider.overrideWith(
            (ref) => CloseYear(_SuccessCloseYearRepository()),
          ),
        ],
      );
      await pumpAppWithRouter(
        tester,
        const CloseYearPage(),
        container: succeedingContainer,
      );
      await tester.pumpAndSettle();

      await tester.tap(_submitButtonOf(CloseYearKeys.submitBar));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Encerrar o ano').last);
      await tester.pumpAndSettle();

      expect(find.text('Ano encerrado.'), findsOneWidget);
    });

    testWidgets('falha ao encerrar mostra a mensagem da falha', (tester) async {
      final failingContainer = ProviderContainer(
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith((ref) async => _club),
          clubRankingProvider('c1', _year).overrideWith(
            (ref) async => Ranking.from(
              year: _year,
              scores: const [
                MemberScore(
                  memberId: 'm1',
                  fullName: 'Maria Silva',
                  points: 120,
                  participations: 12,
                ),
              ],
              status: YearStatus.open(_year),
              hasActivity: true,
            ),
          ),
          closeYearProvider.overrideWith(
            (ref) => CloseYear(_FailingCloseYearRepository()),
          ),
        ],
      );

      await pumpApp(tester, const CloseYearPage(), container: failingContainer);
      await tester.pumpAndSettle();

      await tester.tap(_submitButtonOf(CloseYearKeys.submitBar));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Encerrar o ano').last);
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('menu do clube', () {
    ProviderContainer container() => ProviderContainer();

    Future<void> pump(WidgetTester tester, ProviderContainer container) async {
      final key = GlobalKey<ScaffoldState>();
      await pumpAppWithRouter(
        tester,
        Scaffold(key: key, drawer: const ClubMenu(), body: const SizedBox()),
        container: container,
        destinations: const [
          Routes.activities,
          Routes.members,
          Routes.activityTypes,
          Routes.accesses,
          Routes.closeYear,
          Routes.home,
        ],
      );
      await tester.pumpAndSettle();
      key.currentState!.openDrawer();
      await tester.pumpAndSettle();
    }

    for (final item in [
      (ClubMenuKeys.activitiesItem, Routes.activities),
      (ClubMenuKeys.membersItem, Routes.members),
      (ClubMenuKeys.activityTypesItem, Routes.activityTypes),
      (ClubMenuKeys.accessesItem, Routes.accesses),
      (ClubMenuKeys.closeYearItem, Routes.closeYear),
    ]) {
      testWidgets('item ${item.$2} leva à tela correspondente', (tester) async {
        await pump(tester, container());

        await tester.tap(find.byKey(item.$1));
        await tester.pumpAndSettle();

        expect(find.text('destino: ${item.$2}'), findsOneWidget);
      });
    }

    testWidgets('o rodapé mostra a versão, abaixo do último item', (
      tester,
    ) async {
      // Quem já entrou não vê a tela de entrada — sem isto, o presidente não
      // teria como responder "qual versão você está usando?".
      await pump(tester, container());

      expect(find.byKey(ClubMenuKeys.version), findsOneWidget);
      expect(find.text(VersionLabel.text), findsOneWidget);

      // Rodapé de verdade: fica **abaixo** de "Sair", o último item da lista.
      final versao = tester.getTopLeft(find.byKey(ClubMenuKeys.version)).dy;
      final sair = tester.getBottomLeft(find.byKey(ClubMenuKeys.signOutItem)).dy;
      expect(versao, greaterThanOrEqualTo(sair));
    });

    testWidgets('sair encerra a sessão e volta para a entrada', (tester) async {
      // `Routes.home` é a própria raiz ('/'), então o menu precisa de um
      // caminho inicial diferente para o teste distinguir "ainda no menu" de
      // "voltou para a entrada".
      final fakeClient = SupabaseClient(
        'https://exemplo.supabase.co',
        'chave-de-teste',
        // Sem isto, o `GoTrueClient` agenda um timer de renovação automática
        // que fica pendente e derruba o teste ao final.
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final container2 = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(fakeClient)],
      );
      addTearDown(container2.dispose);

      final scaffoldKey = GlobalKey<ScaffoldState>();
      final router = GoRouter(
        initialLocation: '/menu',
        routes: [
          GoRoute(
            path: Routes.home,
            builder: (context, state) => Text('destino: ${state.uri.path}'),
          ),
          GoRoute(
            path: '/menu',
            builder: (context, state) => Scaffold(
              key: scaffoldKey,
              drawer: const ClubMenu(),
              body: const SizedBox(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container2,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      scaffoldKey.currentState!.openDrawer();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ClubMenuKeys.signOutItem));
      await tester.pumpAndSettle();

      expect(find.text('destino: ${Routes.home}'), findsOneWidget);
    });
  });
}

/// Repositório cujo encerramento sempre dá certo.
class _SuccessCloseYearRepository implements ClubRepository {
  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(YearStatus.open(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Repositório cujo encerramento sempre falha — o ano está aberto, mas a
/// escrita não vai adiante.
class _FailingCloseYearRepository implements ClubRepository {
  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(YearStatus.open(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async => const Result<void>.failure(NetworkFailure());

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}
