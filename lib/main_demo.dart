import 'dart:async';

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
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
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
/// fica em `/admin`; o ranking público, em `/c/modelo-7k2m`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  await initializeDateFormatting(Fmt.locale);

  final store = DemoStore.seed(DateTime.now());
  // One instance for the catalog and for the flag Conta na sequência (REQ-082).
  final demoActivityTypes = DemoActivityTypeRepository(store);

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
            isSignedIn: () => ref.read(demoSignedInProvider),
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
        activityTypeRepositoryProvider.overrideWithValue(demoActivityTypes),
        activityTypeStreakWriterProvider.overrideWithValue(demoActivityTypes),
        activityRepositoryProvider.overrideWithValue(
          DemoActivityRepository(store),
        ),
        attendanceApprovalRepositoryProvider.overrideWithValue(
          DemoAttendanceApprovalRepository(store),
        ),
        membershipDecisionRepositoryProvider.overrideWithValue(
          const DemoMembershipDecisionRepository(),
        ),
        approvalReminderSubscriptionRepositoryProvider.overrideWithValue(
          const DemoApprovalReminderSubscriptionRepository(),
        ),
        activityPollRepositoryProvider.overrideWithValue(
          DemoActivityPollRepository(store),
        ),
        pollResultRepositoryProvider.overrideWithValue(
          DemoPollResultRepository(store),
        ),
        globalCauseRepositoryProvider.overrideWithValue(
          const DemoGlobalCauseRepository(),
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

/// `true` enquanto a demonstração estiver "logada".
///
/// Substitui o `isSignedIn` de produção, que lê a sessão do Supabase Auth.
///
/// **Começa em `true`, e é decisão.** O link do demo é aberto por quem não tem
/// conta nem motivo para inventar uma: parar essa pessoa numa tela de entrada
/// que aceita qualquer coisa não demonstra nada — cobra um passo e ainda deixa
/// a dúvida de o que digitar. Com a sessão já aberta, o `redirectFor` manda `/`
/// para `/clube` e a primeira tela é o ranking, que é a tela principal do
/// sistema.
///
/// A tela de entrada continua alcançável: sair do sistema chama [signOut] e
/// leva a ela, com qualquer credencial servindo para voltar.
final demoSignedInProvider = NotifierProvider<DemoSignedIn, bool>(
  DemoSignedIn.new,
);

class DemoSignedIn extends Notifier<bool> {
  @override
  bool build() => true;

  void signIn() => state = true;

  void signOut() => state = false;
}

/// Entrada e saída da demonstração. Aceita qualquer credencial.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({
    required this.isSignedIn,
    required this.onSignIn,
    required this.onSignOut,
  });

  /// Lê o estado de quem é dono dele — o `demoSignedInProvider`.
  final bool Function() isSignedIn;
  final void Function() onSignIn;
  final void Function() onSignOut;

  /// Sessão forjada, e ela é **obrigatória**.
  ///
  /// Isto devolvia `null` sempre, com a explicação de que quem respondia por
  /// "há alguém logado?" era o `demoSignedInProvider`, pelo override de
  /// `isSignedIn`. Deixou de ser verdade quando o `redirect` do roteador passou
  /// a ler `authRepositoryProvider.currentSession` diretamente
  /// (`app_router.dart`) — e o demo não acompanhou: entrar não levava a lugar
  /// nenhum, porque o roteador continuava vendo sessão nula e devolvia para a
  /// tela de entrada.
  ///
  /// O conteúdo do token não importa: nada aqui fala com o Supabase. O que
  /// importa é ser não-nulo enquanto [isSignedIn] responder `true`.
  static final Session _session = Session(
    accessToken: 'demo',
    tokenType: 'bearer',
    user: User(
      id: 'user-secretario',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: DateTime(2024, 7).toIso8601String(),
      email: '69999990002@${AuthRepository.usernameDomain}',
    ),
  );

  @override
  Session? get currentSession => isSignedIn() ? _session : null;

  @override
  String? get currentUserId => 'user-secretario';

  /// `false` de propósito: é o que faz o aviso do dirigente aparecer na
  /// demonstração, que existe justamente para mostrar as telas como elas são
  /// no primeiro acesso.
  @override
  bool get sawOfficerNotice => false;

  @override
  Future<Result<void>> markOfficerNoticeSeen() async => const Result<void>.success(null);

  /// Emite de verdade, e pelo mesmo motivo da sessão acima.
  ///
  /// Era `Stream.empty()`, e é isto que o `_AuthRefresh` do roteador escuta
  /// para reavaliar o desvio sem recriar o `GoRouter`. Com a stream vazia,
  /// sair do sistema deixava a pessoa parada na tela em que estava.
  final StreamController<AuthState> _changes = StreamController<AuthState>.broadcast();

  @override
  Stream<AuthState> get changes => _changes.stream;

  @override
  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) async {
    _enter();
    return const Result<void>.success(null);
  }

  @override
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) async {
    _enter();
    return const Result<void>.success(null);
  }

  /// Na demonstração não há senha de verdade, então nada a trocar.
  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  /// `false`: the demo signs in as the club secretary, an officer, not a member.
  @override
  bool get isMember => false;

  @override
  String? get currentLogin => '69999990002';

  @override
  Future<Result<void>> changeOwnPassword(String password) async => const Result<void>.success(null);

  @override
  Future<Result<void>> signOut() async {
    onSignOut();
    _changes.add(const AuthState(AuthChangeEvent.signedOut, null));
    return const Result<void>.success(null);
  }

  /// Abre a sessão e avisa o roteador — nesta ordem. Invertida, o
  /// `refreshListenable` reavaliaria o desvio com [isSignedIn] ainda em
  /// `false` e devolveria a pessoa para a tela de entrada.
  void _enter() {
    onSignIn();
    _changes.add(AuthState(AuthChangeEvent.signedIn, _session));
  }
}
