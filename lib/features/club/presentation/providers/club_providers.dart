import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_access_message.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/grant_access.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'club_providers.g.dart';

// ── Injeção ──────────────────────────────────────────────────────────────────
// Sem service locator: o grafo do Riverpod é a injeção, e o teste sobrescreve
// qualquer nó com `overrideWith`.

@Riverpod(keepAlive: true)
ClubRemoteDataSource clubRemoteDataSource(Ref ref) =>
    ClubRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
ClubRepository clubRepository(Ref ref) =>
    ClubRepositoryImpl(ref.watch(clubRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
ClubAccessRepository clubAccessRepository(Ref ref) =>
    ClubAccessRepositoryImpl(ref.watch(clubRemoteDataSourceProvider));

@riverpod
SlugGenerator slugGenerator(Ref ref) => SlugGenerator();

@riverpod
RegisterClub registerClub(Ref ref) {
  final auth = ref.watch(authRepositoryProvider);
  return RegisterClub(
    ref.watch(clubRepositoryProvider),
    ref.watch(slugGeneratorProvider),
    auth.signUpWithPassword,
    // Desfazem a conta do presidente quando o cadastro não chega ao fim:
    // apagar devolve o número para uma nova tentativa; só sair o deixaria
    // ocupado. A do secretário não precisa disto — nasce na transação.
    auth.signOut,
    auth.deleteOrphanAccount,
  );
}

@riverpod
BuildAccessMessage buildAccessMessage(Ref ref) => const BuildAccessMessage();

@riverpod
GrantAccess grantAccess(Ref ref) => GrantAccess(
  ref.watch(clubAccessRepositoryProvider),
  ref.watch(authRepositoryProvider).createAccountFor,
);

@riverpod
CloseYear closeYear(Ref ref) => CloseYear(ref.watch(clubRepositoryProvider));

// ── Leitura ──────────────────────────────────────────────────────────────────

/// Clube da sessão. Todo o trecho logado depende dele.
@riverpod
Future<Club> currentClub(Ref ref) =>
    ref.watch(clubRepositoryProvider).currentClub().unwrap();

/// Clube pelo endereço público.
@riverpod
Future<Club> publicClub(Ref ref, String slug) =>
    ref.watch(clubRepositoryProvider).bySlug(slug).unwrap();

/// Ano leonístico em andamento.
@riverpod
LionsYear currentLionsYear(Ref ref) =>
    LionsYear.fromDate(ref.watch(nowProvider));

/// Anos que o filtro do ranking oferece — só os que têm atividade lançada.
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
