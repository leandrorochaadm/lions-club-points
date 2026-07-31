import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/config/url_strategy.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/admin/presentation/admin_page.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Entrypoint de **demonstração**: o app inteiro, sem Supabase.
///
/// ```bash
/// fvm flutter run -d chrome -t lib/main_demo.dart
/// ```
///
/// Serve para conferir as telas. Troca apenas os repositórios — a camada de
/// dados — por implementações em memória (`lib/demo/`). Telas, providers,
/// usecases, tema e roteador são os de produção: é por isso que o que se vê
/// aqui é o que o clube vê.
///
/// Nada em `lib/main.dart` importa este arquivo, então nem o demo nem os dados
/// de exemplo entram no aplicativo publicado.
///
/// Entrada: **qualquer usuário e senha**. A área do administrador da plataforma
/// fica em `/admin`; o ranking público, em `/c/lions-ji-parana-7k2m`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  await initializeDateFormatting(Fmt.locale);

  final store = DemoStore.seed(DateTime.now());

  runApp(
    ProviderScope(
      // A lista fica aqui, e não numa função que a devolva, porque o tipo
      // `Override` não faz parte da API pública do Riverpod 3 — não há como
      // nomeá-lo no retorno de um helper.
      overrides: [
        // Sessão fingida: o roteador só pergunta se há alguém logado.
        isSignedInProvider.overrideWith(
          (ref) => ref.watch(demoSignedInProvider),
        ),
        authRepositoryProvider.overrideWith(
          (ref) => DemoAuthRepository(
            onSignIn: () => ref.read(demoSignedInProvider.notifier).signIn(),
            onSignOut: () => ref.read(demoSignedInProvider.notifier).signOut(),
          ),
        ),

        // Repositórios em memória, no lugar exato dos de `data/`.
        clubRepositoryProvider.overrideWithValue(DemoClubRepository(store)),
        clubAccessRepositoryProvider.overrideWithValue(
          DemoClubAccessRepository(store),
        ),
        memberRepositoryProvider.overrideWithValue(DemoMemberRepository(store)),
        activityTypeRepositoryProvider.overrideWithValue(
          DemoActivityTypeRepository(store),
        ),
        activityRepositoryProvider.overrideWithValue(
          DemoActivityRepository(store),
        ),
        bonusReasonRepositoryProvider.overrideWithValue(
          DemoBonusReasonRepository(store),
        ),
        bonusEntryRepositoryProvider.overrideWithValue(
          DemoBonusEntryRepository(store),
        ),
        rankingRepositoryProvider.overrideWithValue(
          DemoRankingRepository(store),
        ),
        adminRepositoryProvider.overrideWithValue(DemoAdminRepository(store)),
      ],
      child: const LionsClubPointsApp(),
    ),
  );
}

/// `true` depois que alguém "entrou" na demonstração.
///
/// Substitui o `isSignedIn` de produção, que lê a sessão do Supabase Auth.
/// Começa em `false` para a tela de entrada aparecer.
final demoSignedInProvider = NotifierProvider<DemoSignedIn, bool>(
  DemoSignedIn.new,
);

class DemoSignedIn extends Notifier<bool> {
  @override
  bool build() => false;

  void signIn() => state = true;

  void signOut() => state = false;
}

/// Entrada e saída da demonstração. Aceita qualquer credencial.
class DemoAuthRepository implements AuthRepository {
  const DemoAuthRepository({required this.onSignIn, required this.onSignOut});

  final void Function() onSignIn;
  final void Function() onSignOut;

  /// A sessão de verdade não existe aqui: quem responde se há alguém logado é
  /// o `demoSignedInProvider`, que substitui `isSignedIn`.
  @override
  Session? get currentSession => null;

  @override
  String? get currentUserId => 'user-secretario';

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) async {
    onSignIn();
    return const Result<void>.success(null);
  }

  /// Na demonstração não há conta órfã a apagar: nada é criado de verdade.
  @override
  Future<Result<void>> deleteOrphanAccount() async =>
      const Result<void>.success(null);


  @override
  Future<Result<void>> signInWithGoogle() async {
    onSignIn();
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) async {
    onSignIn();
    return const Result<void>.success(null);
  }

  /// Conceder acesso a outra pessoa não troca a sessão de quem está usando o
  /// sistema — nem aqui, nem no aplicativo de verdade.
  @override
  Future<Result<String>> createAccountFor({
    required String username,
    required String password,
  }) async => Result<String>.success('user-$username');

  /// Na demonstração não há senha de verdade, então nada a trocar.
  @override
  bool get mustChangePassword => false;

  @override
  String? get currentLogin => '69999990002';

  @override
  bool get hasGoogleIdentity => false;

  @override
  Future<Result<void>> linkGoogle() async => const Result<void>.success(null);

  @override
  Future<Result<void>> finishGoogleSetup() async =>
      const Result<void>.success(null);

  @override
  Future<Result<void>> changeOwnPassword(String password) async =>
      const Result<void>.success(null);

  @override
  Future<Result<void>> signOut() async {
    onSignOut();
    return const Result<void>.success(null);
  }
}
