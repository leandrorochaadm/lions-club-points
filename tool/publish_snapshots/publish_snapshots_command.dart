import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activities/data/datasources/pocketbase_activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/club/data/datasources/club_directory_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_directory_repository_impl.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/ranking/data/datasources/pocketbase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/republish_snapshots.dart';
import 'package:pocketbase/pocketbase.dart';

import 'publish_snapshots_options.dart';

const int _exitOk = 0;
const int _exitFailed = 1;
const int _exitUsage = 2;
const int _exitLogin = 3;

T _noLegacy<T>() => throw StateError('legacy data source is not available in tool/publish_snapshots');

String _checkText(SnapshotCheck check) => switch (check) {
  SnapshotCheck.visible => 'visível na página pública',
  SnapshotCheck.hiddenBlocked => 'bloqueado: oculto, como esperado',
  SnapshotCheck.visibleWhileBlocked => 'bloqueado, mas visível sem login',
  SnapshotCheck.missingClub => 'não aparece na página pública',
  SnapshotCheck.missingYear => 'ano sem retrato publicado',
  SnapshotCheck.failed => 'não foi possível conferir',
};

String _years(List<LionsYear> years) => years.map((year) => year.label).join(', ');

/// Publica de novo os retratos públicos de todos os clubes e imprime o
/// relatório. Devolve o código de saída (0, 1, 2 ou 3); nunca chama `exit()`.
Future<int> runPublishSnapshots(
  List<String> args, {
  required Map<String, String> environment,
  required StringSink out,
  PocketBase Function(String url) clientFactory = PocketBase.new,
  DateTime Function() now = DateTime.now,
}) async {
  final PublishSnapshotsOptions options;
  try {
    options = PublishSnapshotsOptions.parse(args, environment);
  } on PublishSnapshotsUsageException catch (e) {
    out
      ..writeln(e.message)
      ..writeln()
      ..writeln(PublishSnapshotsOptions.usage);
    return _exitUsage;
  }
  if (options.help) {
    out.writeln(PublishSnapshotsOptions.usage);
    return _exitOk;
  }

  out
    ..writeln('Destino: ${options.url} (${options.isLocal ? 'local' : 'remoto'})')
    ..writeln('Modo: ${options.apply ? 'gravação' : 'simulação'}');

  try {
    final admin = clientFactory(options.url.toString());
    try {
      await admin.collection(PbCollections.superusers).authWithPassword(options.email, options.password);
    } on ClientException catch (e) {
      out.writeln(switch (mapPocketBaseError(e)) {
        AuthenticationException() => 'O PocketBase recusou o login do superusuário.',
        NetworkException() => 'Não foi possível falar com o PocketBase.',
        _ => 'Não foi possível entrar no PocketBase.',
      });
      return _exitLogin;
    }

    final activityRemote = PocketBaseActivityRemoteDataSource(() => admin);
    final rankingRepository = RankingRepositoryImpl(
      PocketBaseRankingRemoteDataSource(() => admin, legacy: _noLegacy<RankingRemoteDataSource>),
    );
    final clubRepository = ClubRepositoryImpl(
      PocketBaseClubRemoteDataSource(() => admin, legacy: _noLegacy<ClubRemoteDataSource>, now: now),
    );
    final compute = ComputeScores(
      sources: rankingRepository,
      activities: ActivityRepositoryImpl(activityRemote),
      attendances: AttendanceRepositoryImpl(activityRemote),
      now: now,
    );
    final publish = PublishPublicSnapshot(
      snapshots: rankingRepository,
      compute: compute,
      ranking: rankingRepository,
      club: clubRepository,
    );
    final anonymous = options.apply ? clientFactory(options.url.toString()) : null;
    // Sem login: a conferência tem de ver o que o público vê.
    final publicView = options.apply
        ? RankingRepositoryImpl(
            PocketBaseRankingRemoteDataSource(
              () => anonymous!,
              legacy: _noLegacy<RankingRemoteDataSource>,
            ),
          )
        : rankingRepository;
    final republish = RepublishSnapshots(
      directory: ClubDirectoryRepositoryImpl(ClubDirectoryRemoteDataSource(() => admin)),
      club: clubRepository,
      publish: publish,
      publicView: publicView,
      now: now,
    );

    final planned = await republish.plan();
    final List<SnapshotTarget> targets;
    if (planned.failureOrNull case final failure?) {
      out.writeln(failure.message);
      return _exitFailed;
    }
    targets = planned.valueOrNull ?? const [];
    if (targets.isEmpty) {
      out.writeln('Nenhum clube encontrado.');
      return _exitOk;
    }

    var pairs = 0;
    var anyTargetFailed = false;
    for (final target in targets) {
      final club = target.club;
      final blocked = club.blockedAt == null ? '' : ' (bloqueado)';
      if (target.failure case final failure?) {
        anyTargetFailed = true;
        out.writeln('${club.name} [${club.slug}]$blocked: ${failure.message}');
      } else {
        pairs += target.years.length;
        out.writeln('${club.name} [${club.slug}]$blocked: ${_years(target.years)}');
      }
    }
    out.writeln('Clubes: ${targets.length}. Publicações previstas: $pairs.');

    if (!options.apply) {
      out.writeln('Simulação: nada foi gravado. Rode de novo com --apply para publicar.');
      return anyTargetFailed ? _exitFailed : _exitOk;
    }

    final outcomes = await republish.publishAll(targets);
    for (final outcome in outcomes) {
      out.writeln('${outcome.club.slug} ${outcome.year.label}: ${outcome.failure?.message ?? 'publicado'}');
    }
    final verifications = await republish.verify(targets);
    for (final item in verifications) {
      final year = item.year == null ? '' : ' ${item.year!.label}';
      final detail = item.failure == null ? '' : ' (${item.failure!.message})';
      out.writeln('${item.club.slug}$year: ${_checkText(item.check)}$detail');
    }

    final allOk = !anyTargetFailed && outcomes.every((o) => o.isSuccess) && verifications.every((v) => v.isOk);
    return allOk ? _exitOk : _exitFailed;
  } on Object catch (e) {
    out.writeln('Erro inesperado: ${e.runtimeType}');
    return _exitFailed;
  }
}
