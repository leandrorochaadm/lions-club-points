import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/datasources/pocketbase_activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/get_activity_participants.dart';
import 'package:lions_club_points/features/activities/domain/usecases/restore_activity_type.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/start_quick_meeting.dart';
import 'package:lions_club_points/features/activities/domain/usecases/update_activity_type.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'activity_providers.g.dart';

@Riverpod(keepAlive: true)
ActivityRemoteDataSource activityRemoteDataSource(Ref ref) =>
    // O cliente é resolvido no primeiro pedido: montar o grafo não pode exigir
    // o servidor.
    PocketBaseActivityRemoteDataSource(() => ref.read(pocketBaseProvider));

@Riverpod(keepAlive: true)
AttendanceRepository attendanceRepository(Ref ref) =>
    AttendanceRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
ActivityTypeRepository activityTypeRepository(Ref ref) =>
    ActivityTypeRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
ActivityRepository activityRepository(Ref ref) => ActivityRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
GlobalCauseRepository globalCauseRepository(Ref ref) =>
    GlobalCauseRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@riverpod
CreateActivityType createActivityType(Ref ref) {
  final now = ref.watch(nowProvider);
  return CreateActivityType(
    ref.watch(activityTypeRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
    now: () => now,
  );
}

@riverpod
RestoreActivityType restoreActivityType(Ref ref) {
  final now = ref.watch(nowProvider);
  return RestoreActivityType(
    ref.watch(activityTypeRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
    now: () => now,
  );
}

@riverpod
SaveActivity saveActivity(Ref ref) => SaveActivity(
  ref.watch(activityRepositoryProvider),
  clubs: ref.watch(clubRepositoryProvider),
  publisher: ref.watch(publicSnapshotPublisherProvider),
);

@riverpod
UpdateActivityType updateActivityType(Ref ref) {
  final now = ref.watch(nowProvider);
  return UpdateActivityType(
    ref.watch(activityTypeRepositoryProvider),
    publisher: ref.watch(publicSnapshotPublisherProvider),
    now: () => now,
  );
}

@riverpod
StartQuickMeeting startQuickMeeting(Ref ref) => StartQuickMeeting(
  ref.watch(activityTypeRepositoryProvider),
  ref.watch(activityRepositoryProvider),
);

@riverpod
CancelActivity cancelActivity(Ref ref) => CancelActivity(
  ref.watch(activityRepositoryProvider),
  publisher: ref.watch(publicSnapshotPublisherProvider),
);

/// Tipos oferecidos — os que aparecem no lançamento de uma participação nova.
@riverpod
Future<List<ActivityType>> offeredActivityTypes(Ref ref, String clubId) =>
    ref.watch(activityTypeRepositoryProvider).list(clubId).unwrap();

/// Todos os tipos, inclusive os que deixaram de ser oferecidos — a tela de
/// manutenção precisa mostrá-los.
@riverpod
Future<List<ActivityType>> allActivityTypes(Ref ref, String clubId) =>
    ref.watch(activityTypeRepositoryProvider).list(clubId, onlyOffered: false).unwrap();

/// As oito causas globais do Lions.
///
/// `keepAlive` porque a lista é global e imutável na prática: recarregá-la a cada
/// abertura do formulário seria uma consulta por lançamento, sempre com a mesma
/// resposta. Repasse puro do repositório — sem decisão nem composição, o provider
/// fala com ele direto, como o guia de convenções permite.
@Riverpod(keepAlive: true)
Future<List<GlobalCause>> globalCauses(Ref ref) => ref.watch(globalCauseRepositoryProvider).list().unwrap();

@riverpod
Future<List<Activity>> clubActivities(Ref ref, String clubId, LionsYear year) =>
    ref.watch(activityRepositoryProvider).listByYear(clubId, year).unwrap();

@riverpod
Future<Activity> activityById(Ref ref, String activityId) =>
    ref.watch(activityRepositoryProvider).byId(activityId).unwrap();

/// Quem já está marcado como presente. Semeia o formulário **uma vez**; dali em
/// diante o dono do estado é o formulário, e ele não volta a ler este provider.
@riverpod
Future<Set<String>> activityAttendance(Ref ref, String activityId) =>
    ref.watch(activityRepositoryProvider).attendanceOf(activityId).unwrap();

@riverpod
GetActivityParticipants getActivityParticipants(Ref ref) => GetActivityParticipants(
  ref.watch(activityRepositoryProvider),
  ref.watch(memberRepositoryProvider),
);

/// Quem esteve presente, **com nome e em ordem alfabética** — o que a ficha da
/// participação lista.
///
/// Passa pelo usecase porque compõe duas leituras e depende da feature de
/// associados; o provider daqui watch a **interface de domínio** dela, nunca o
/// provider de tela.
@riverpod
Future<List<Member>> activityParticipants(Ref ref, String clubId, String activityId) =>
    ref.watch(getActivityParticipantsProvider)(clubId: clubId, activityId: activityId).unwrap();
