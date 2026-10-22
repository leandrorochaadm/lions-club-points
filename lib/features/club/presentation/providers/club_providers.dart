import 'dart:math';
import 'package:lions_club_points/core/data/legacy_unavailable.dart';
import 'package:lions_club_points/core/data/record_id.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_access_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_invite_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/get_founder_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/get_invite_preview.dart';
import 'package:lions_club_points/features/club/domain/usecases/manage_access.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'club_providers.g.dart';

// ── Injeção ──────────────────────────────────────────────────────────────────
// Sem service locator: o grafo do Riverpod é a injeção, e o teste sobrescreve
// qualquer nó com `overrideWith`.

@Riverpod(keepAlive: true)
ClubRemoteDataSource clubRemoteDataSource(Ref ref) => PocketBaseClubRemoteDataSource(
  // O cliente é resolvido no primeiro pedido: montar o grafo não pode exigir o servidor.
  () => ref.read(pocketBaseProvider),
  legacy: legacyUnavailable,
);

@Riverpod(keepAlive: true)
ClubRepository clubRepository(Ref ref) => ClubRepositoryImpl(ref.watch(clubRemoteDataSourceProvider));

/// O contrato novo de convite, ou `null` se o repositório ainda for o legado
/// (os usecases caem no caminho antigo). Legado da migração.
@Riverpod(keepAlive: true)
InviteRepository? inviteRepository(Ref ref) {
  final repository = ref.watch(clubRepositoryProvider);
  return repository is InviteRepository ? repository as InviteRepository : null;
}

@Riverpod(keepAlive: true)
ClubAccessRepository clubAccessRepository(Ref ref) => ClubAccessRepositoryImpl(ref.watch(clubRemoteDataSourceProvider));

/// O contrato novo de gestão de acesso, ou `null` se o repositório sobrescrito
/// não o conhece (o `ManageAccess` cai no caminho legado). Legado da migração.
@Riverpod(keepAlive: true)
AccessManagementRepository? accessManagementRepository(Ref ref) {
  final repository = ref.watch(clubAccessRepositoryProvider);
  return repository is AccessManagementRepository ? repository as AccessManagementRepository : null;
}

@riverpod
SlugGenerator slugGenerator(Ref ref) => SlugGenerator();

/// Não recebe mais nada de autenticação para criar conta: quem cadastra o clube
/// já entrou pelo convite, e não há conta a criar nem a desfazer. O id da
/// sessão só identifica o fundador.
@riverpod
RegisterClub registerClub(Ref ref) {
  final invites = ref.watch(inviteRepositoryProvider);
  final legacy = ref.watch(clubRepositoryProvider);
  final slugs = ref.watch(slugGeneratorProvider);
  if (invites == null) return RegisterClub(legacy, slugs);
  final auth = ref.watch(authRepositoryProvider);
  final now = ref.watch(nowProvider);
  return RegisterClub(
    legacy,
    slugs,
    invites: invites,
    currentUserId: () => auth.currentUserId,
    now: () => now,
    // O código do convite é a chave de leitura anônima dele.
    random: Random.secure(),
    newId: RecordId.generate,
  );
}

/// Passa pelo caso de uso, que decide cargo, prazo e alvo; o servidor só
/// autoriza.
@riverpod
ManageAccess manageAccess(Ref ref) {
  final management = ref.watch(accessManagementRepositoryProvider);
  final repository = ref.watch(clubAccessRepositoryProvider);
  final now = ref.watch(nowProvider);
  if (management == null) return ManageAccess(repository, () => now, Random.secure());
  final auth = ref.watch(authRepositoryProvider);
  // O código do convite é a chave da leitura anônima dele.
  return ManageAccess(
    repository,
    () => now,
    Random.secure(),
    management: management,
    currentUserId: () => auth.currentUserId,
    clubs: ref.watch(clubRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
  );
}

@riverpod
AcceptInvite acceptInvite(Ref ref) {
  final invites = ref.watch(inviteRepositoryProvider);
  final auth = ref.watch(authRepositoryProvider);
  if (invites == null) return AcceptInvite(ref.watch(clubRepositoryProvider), auth.signUpWithPassword);
  // O objeto `auth`, e não o `ref`, dentro da closure: o id muda depois do
  // `signUp`, e o `ref` não vale depois que o provider é descartado.
  final now = ref.watch(nowProvider);
  return AcceptInvite(
    ref.watch(clubRepositoryProvider),
    auth.signUpWithPassword,
    invites: invites,
    currentUserId: () => auth.currentUserId,
    now: () => now,
    newId: RecordId.generate,
    publisher: ref.watch(publicSnapshotPublisherProvider),
  );
}

@riverpod
GetInvitePreview getInvitePreview(Ref ref) {
  final invites = ref.watch(inviteRepositoryProvider);
  final legacy = ref.watch(clubRepositoryProvider);
  if (invites == null) return GetInvitePreview(legacy);
  final auth = ref.watch(authRepositoryProvider);
  final now = ref.watch(nowProvider);
  return GetInvitePreview(legacy, invites: invites, currentUserId: () => auth.currentUserId, now: () => now);
}

@riverpod
GetFounderInvite getFounderInvite(Ref ref) =>
    GetFounderInvite(ref.watch(clubRepositoryProvider), invites: ref.watch(inviteRepositoryProvider));

@riverpod
BuildInviteMessage buildInviteMessage(Ref ref) => const BuildInviteMessage();

@riverpod
BuildAccessMessage buildAccessMessage(Ref ref) => const BuildAccessMessage();

@riverpod
CloseYear closeYear(Ref ref) =>
    CloseYear(ref.watch(clubRepositoryProvider), publisher: ref.watch(publicSnapshotPublisherProvider));

// ── Leitura ──────────────────────────────────────────────────────────────────

/// Clube da sessão. Todo o trecho logado depende dele.
@riverpod
Future<Club> currentClub(Ref ref) => ref.watch(clubRepositoryProvider).currentClub().unwrap();

/// Clube pelo endereço público.
@riverpod
Future<Club> publicClub(Ref ref, String slug) => ref.watch(clubRepositoryProvider).bySlug(slug).unwrap();

/// Ano leonístico em andamento.
@riverpod
LionsYear currentLionsYear(Ref ref) => LionsYear.fromDate(ref.watch(nowProvider));

/// Anos que o filtro do ranking oferece — só os que têm participação lançada.
@riverpod
Future<List<LionsYear>> clubYears(Ref ref, String clubId) =>
    ref.watch(clubRepositoryProvider).yearsWithActivity(clubId).unwrap();

@riverpod
Future<List<LionsYear>> publicClubYears(Ref ref, String slug) =>
    ref.watch(clubRepositoryProvider).publicYearsWithActivity(slug).unwrap();

/// Estado do ano: é o que desabilita o envio antes do toque quando o ano
/// está encerrado.
@riverpod
Future<YearStatus> yearStatus(Ref ref, String clubId, LionsYear year) =>
    ref.watch(clubRepositoryProvider).yearStatus(clubId, year).unwrap();

@riverpod
Future<YearStatus> publicYearStatus(Ref ref, String slug, LionsYear year) =>
    ref.watch(clubRepositoryProvider).publicYearStatus(slug, year).unwrap();

@riverpod
Future<List<ClubAccess>> clubAccesses(Ref ref, String clubId) =>
    ref.watch(clubAccessRepositoryProvider).list(clubId).unwrap();

/// O acesso de quem está usando o sistema agora — o próprio, entre os dois do
/// clube.
///
/// **Não é composição**: é a mesma leitura de [clubAccesses], reduzida à linha
/// de quem está autenticado. Nenhuma entidade nova é montada e nenhuma decisão
/// de domínio é tomada aqui — o que fazer com o cargo é assunto de quem lê.
///
/// `null` quando a sessão não bate com acesso nenhum: é o que acontece no
/// instante entre a saída e o redirecionamento, e a tela precisa sobreviver a
/// ele sem quebrar.
@riverpod
Future<ClubAccess?> myClubAccess(Ref ref, String clubId) async {
  final userId = ref.watch(authRepositoryProvider).currentUserId;
  if (userId == null) return null;
  final accesses = await ref.watch(clubAccessesProvider(clubId).future);
  for (final access in accesses) {
    if (access.authUserId == userId) return access;
  }
  return null;
}

/// Prévia do convite, por código.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o provider fala
/// com o repositório direto, e o `.unwrap()` é a fronteira inteira. Quem decide
/// o que fazer com cada estado é a tela, lendo a entidade.
///
/// Família por código porque a tela recebe o código pelo endereço, e duas abas
/// abertas em convites diferentes não podem compartilhar resposta.
@riverpod
Future<InvitePreview> invitePreview(Ref ref, String code) => ref.watch(getInvitePreviewProvider)(code).unwrap();

/// Se a conta em sessão pode cadastrar clube.
///
/// **Repasse puro**: um método, sem decisão e sem composição — o `.unwrap()` é
/// a fronteira inteira. A decisão está na entidade (`canRegisterClub`), e é ela
/// que as duas telas consultam.
///
/// **Não invalide este provider enquanto o formulário de cadastro estiver
/// aberto.** O `AsyncView` que o consome semeia a tela; um `invalidate` externo
/// derrubaria a subárvore levando junto o que a pessoa digitou. O único
/// `invalidate` permitido é o `onRetry`, que só existe no ramo de erro — onde
/// formulário nenhum chegou a ser montado.
@riverpod
Future<FounderInvite> founderInvite(Ref ref) => ref.watch(getFounderInviteProvider)().unwrap();

/// Convite pendente do outro dirigente. Repasse puro, como o anterior.
///
/// Sem nova tentativa automática: o cartão já oferece "tentar de novo", e a
/// tentativa em segundo plano deixaria um temporizador vivo nas telas que não
/// dependem do convite.
@Riverpod(retry: _noRetry)
Future<PartnerInvite?> partnerInvite(Ref ref) => ref.watch(clubAccessRepositoryProvider).partnerInvite().unwrap();

Duration? _noRetry(int retryCount, Object error) => null;
