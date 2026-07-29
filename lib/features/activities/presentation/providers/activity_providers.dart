import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/start_quick_meeting.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'activity_providers.g.dart';

@Riverpod(keepAlive: true)
ActivityRemoteDataSource activityRemoteDataSource(Ref ref) =>
    ActivityRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
ActivityTypeRepository activityTypeRepository(Ref ref) =>
    ActivityTypeRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
ActivityRepository activityRepository(Ref ref) =>
    ActivityRepositoryImpl(ref.watch(activityRemoteDataSourceProvider));

@riverpod
StartQuickMeeting startQuickMeeting(Ref ref) => StartQuickMeeting(
  ref.watch(activityTypeRepositoryProvider),
  ref.watch(activityRepositoryProvider),
);

@riverpod
CancelActivity cancelActivity(Ref ref) =>
    CancelActivity(ref.watch(activityRepositoryProvider));

/// Tipos oferecidos — os que aparecem no cadastro de uma atividade nova.
@riverpod
Future<List<ActivityType>> offeredActivityTypes(Ref ref, String clubId) =>
    ref.watch(activityTypeRepositoryProvider).list(clubId).unwrap();

/// Todos os tipos, inclusive os que deixaram de ser oferecidos — a tela de
/// manutenção precisa mostrá-los.
@riverpod
Future<List<ActivityType>> allActivityTypes(Ref ref, String clubId) => ref
    .watch(activityTypeRepositoryProvider)
    .list(clubId, onlyOffered: false)
    .unwrap();

@riverpod
Future<List<Activity>> clubActivities(Ref ref, String clubId, LionsYear year) =>
    ref.watch(activityRepositoryProvider).listByYear(clubId, year).unwrap();

@riverpod
Future<Activity> activityById(Ref ref, String activityId) =>
    ref.watch(activityRepositoryProvider).byId(activityId).unwrap();

/// Quem já está marcado como presente. Semeia a tela de presença **uma vez**;
/// dali em diante o dono do estado é o formulário.
@riverpod
Future<Set<String>> activityAttendance(Ref ref, String activityId) =>
    ref.watch(activityRepositoryProvider).attendanceOf(activityId).unwrap();
