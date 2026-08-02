import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_access_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_invite_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

/// Cliente do Supabase que nunca chega à rede de verdade — o suficiente para
/// os providers de injeção poderem ser construídos e observados.
SupabaseClient _fakeClient() => SupabaseClient(
  'https://exemplo.supabase.co',
  'chave-de-teste',
  httpClient: MockClient((request) async => http.Response('[]', 200)),
);

void main() {
  group('injeção', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_fakeClient())],
      );
    });

    tearDown(() => container.dispose());

    test('clubRemoteDataSource monta a partir do cliente do Supabase', () {
      expect(
        container.read(clubRemoteDataSourceProvider),
        isA<ClubRemoteDataSource>(),
      );
    });

    test('clubRepository monta a implementação concreta', () {
      expect(container.read(clubRepositoryProvider), isA<ClubRepositoryImpl>());
    });

    test('clubAccessRepository monta a implementação concreta', () {
      expect(
        container.read(clubAccessRepositoryProvider),
        isA<ClubAccessRepositoryImpl>(),
      );
    });

    test('slugGenerator devolve uma instância nova', () {
      expect(container.read(slugGeneratorProvider), isA<SlugGenerator>());
    });

    test(
      'registerClub compõe repositório, gerador de slug e portas de auth',
      () {
        expect(container.read(registerClubProvider), isA<RegisterClub>());
      },
    );

    test('buildAccessMessage devolve o caso de uso do domínio', () {
      expect(
        container.read(buildAccessMessageProvider),
        isA<BuildAccessMessage>(),
      );
    });

    test('acceptInvite compõe o repositório e a criação de conta', () {
      expect(container.read(acceptInviteProvider), isA<AcceptInvite>());
    });

    test('buildInviteMessage devolve o caso de uso do domínio', () {
      expect(
        container.read(buildInviteMessageProvider),
        isA<BuildInviteMessage>(),
      );
    });

    test('closeYear compõe o repositório do clube', () {
      expect(container.read(closeYearProvider), isA<CloseYear>());
    });
  });

  group('leitura', () {
    late _SpyRepository repo;
    late ProviderContainer container;

    setUp(() {
      repo = _SpyRepository();
      container = ProviderContainer(
        overrides: [clubRepositoryProvider.overrideWithValue(repo)],
      );
    });

    tearDown(() => container.dispose());

    test('currentClub repassa o clube da sessão', () async {
      final club = await container.read(currentClubProvider.future);
      expect(club, _club);
    });

    test('publicClub repassa o clube pelo slug', () async {
      final club = await container.read(
        publicClubProvider('lions-ji-parana-7k2m').future,
      );
      expect(club, _club);
      expect(repo.slugPedido, 'lions-ji-parana-7k2m');
    });

    test('currentLionsYear deriva o ano leonístico da data atual', () {
      final container2 = ProviderContainer(
        overrides: [nowProvider.overrideWithValue(DateTime(2026, 9, 10))],
      );
      addTearDown(container2.dispose);
      expect(
        container2.read(currentLionsYearProvider),
        LionsYear.fromDate(DateTime(2026, 9, 10)),
      );
    });

    test('clubYears repassa os anos com atividade', () async {
      final years = await container.read(clubYearsProvider('c1').future);
      expect(years, [const LionsYear(2026)]);
    });

    test('publicClubYears repassa os anos com atividade do público', () async {
      final years = await container.read(
        publicClubYearsProvider('lions-ji-parana-7k2m').future,
      );
      expect(years, [const LionsYear(2026)]);
    });

    test('yearStatus repassa o estado do ano', () async {
      final status = await container.read(
        yearStatusProvider('c1', const LionsYear(2026)).future,
      );
      expect(status.isClosed, isFalse);
    });

    test('publicYearStatus repassa o estado do ano pelo público', () async {
      final status = await container.read(
        publicYearStatusProvider(
          'lions-ji-parana-7k2m',
          const LionsYear(2026),
        ).future,
      );
      expect(status.isClosed, isFalse);
    });

    test('clubAccesses repassa a lista de acessos', () async {
      final container2 = ProviderContainer(
        overrides: [clubAccessRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container2.dispose);
      final accesses = await container2.read(clubAccessesProvider('c1').future);
      expect(accesses, isEmpty);
    });

    group('myClubAccess', () {
      /// Os dois acessos do clube — o teste escolhe qual é "o meu" pelo id da
      /// sessão.
      const outros = [
        ClubAccess(
          id: 'ac1',
          clubId: 'c1',
          role: ClubRole.president,
          memberId: 'm-presidente',
          memberName: 'Ana',
          authUserId: 'u-presidente',
        ),
        ClubAccess(
          id: 'ac2',
          clubId: 'c1',
          role: ClubRole.secretary,
          memberId: 'm-secretario',
          memberName: 'Bruno',
          authUserId: 'u-secretario',
        ),
      ];

      ProviderContainer comSessao(String? userId) {
        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuth(userId)),
            clubAccessesProvider('c1').overrideWith((ref) async => outros),
          ],
        );
        addTearDown(container.dispose);
        return container;
      }

      test('devolve o acesso da sessão, e não o do outro cargo', () async {
        final meu = await comSessao('u-secretario').read(myClubAccessProvider('c1').future);
        expect(meu?.role, ClubRole.secretary);
        expect(meu?.memberId, 'm-secretario');
      });

      test('sem sessão, devolve nulo sem consultar o clube', () async {
        // É o instante entre a saída e o redirecionamento: a tela precisa
        // sobreviver a ele.
        expect(await comSessao(null).read(myClubAccessProvider('c1').future), isNull);
      });

      test('sessão que não bate com acesso nenhum devolve nulo', () async {
        expect(
          await comSessao('u-desconhecido').read(myClubAccessProvider('c1').future),
          isNull,
        );
      });
    });
  });
}

/// Sessão de mentira: só o `currentUserId` importa para `myClubAccess`.
class _FakeAuth implements AuthRepository {
  _FakeAuth(this._userId);

  final String? _userId;

  @override
  String? get currentUserId => _userId;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

const _invite = PartnerInvite(code: 'LIONS-3F8PQR', role: ClubRole.secretary);

/// Repositório que só devolve sucesso — o foco do teste é a fronteira do
/// provider, não a regra de negócio do repositório.
class _SpyRepository implements ClubRepository, ClubAccessRepository {
  String? slugPedido;
  String? codigoPedido;

  @override
  Future<Result<Club>> currentClub() async => const Result.success(_club);

  @override
  Future<Result<FounderInvite>> founderInvite() async => const Result.success(FounderInvite(pending: true));

  @override
  Future<Result<Club>> bySlug(String slug) async {
    slugPedido = slug;
    return const Result.success(_club);
  }

  @override
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId) async => const Result.success([LionsYear(2026)]);

  @override
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug) async => const Result.success([LionsYear(2026)]);

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(YearStatus.open(year));

  @override
  Future<Result<YearStatus>> publicYearStatus(
    String slug,
    LionsYear year,
  ) async => Result.success(YearStatus.open(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async => const Result.success(null);

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async => const Result.success(
    ClubRegistration(club: _club, partnerInvite: _invite),
  );

  @override
  Future<Result<InvitePreview>> invitePreview(String code) async {
    codigoPedido = code;
    return const Result.success(
      InvitePreview(status: InviteStatus.valid, kind: InviteKind.founder),
    );
  }

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) async => const Result.success(null);

  @override
  Future<Result<PartnerInvite?>> partnerInvite() async => const Result<PartnerInvite?>.success(_invite);

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite() async => const Result.success(_invite);

  @override
  Future<Result<void>> revokePartnerInvite() async => const Result.success(null);

  @override
  Future<Result<List<ClubAccess>>> list(String clubId) async => const Result.success([]);

  @override
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) async => const Result.success(null);

  @override
  Future<Result<String>> resetAccess(ClubRole role) async => const Result.success('login');
}
