import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';

/// O que a conferência da página pública encontrou.
enum SnapshotCheck { visible, hiddenBlocked, visibleWhileBlocked, missingClub, missingYear, failed }

/// Um clube e os anos que serão publicados para ele.
class SnapshotTarget {
  const SnapshotTarget({required this.club, required this.years, this.failure});

  final Club club;
  final List<LionsYear> years;

  /// Falha ao ler os anos do clube; o clube não é publicado nem conferido.
  final Failure? failure;

  bool get isReady => failure == null;
}

/// Resultado da publicação de um par clube × ano.
class SnapshotOutcome {
  const SnapshotOutcome({required this.club, required this.year, this.failure});

  final Club club;
  final LionsYear year;
  final Failure? failure;

  bool get isSuccess => failure == null;
}

/// Resultado da conferência, sem login, de um clube (ou de um ano dele).
class SnapshotVerification {
  const SnapshotVerification({required this.club, required this.check, this.year, this.failure});

  final Club club;
  final LionsYear? year;
  final SnapshotCheck check;
  final Failure? failure;

  bool get isOk => check == SnapshotCheck.visible || check == SnapshotCheck.hiddenBlocked;
}

/// Republica os retratos públicos de todos os clubes, sem cálculo próprio: o
/// ranking vem do [PublishPublicSnapshot].
class RepublishSnapshots {
  const RepublishSnapshots({
    required ClubDirectoryRepository directory,
    required ClubRepository club,
    required PublishPublicSnapshot publish,
    required PublicSnapshotRepository publicView,
    required DateTime Function() now,
  }) : _directory = directory,
       _club = club,
       _publish = publish,
       _publicView = publicView,
       _now = now;

  final ClubDirectoryRepository _directory;
  final ClubRepository _club;
  final PublishPublicSnapshot _publish;

  /// Repositório **sem login**: a conferência tem de enxergar o que o público
  /// enxerga, e não o que o superusuário enxerga.
  final PublicSnapshotRepository _publicView;
  final DateTime Function() _now;

  /// Lista os clubes e os anos a publicar, um clube de cada vez.
  ///
  /// O ano em andamento entra sempre, mesmo sem atividade: é o ano que a página
  /// pública abre, e sem ele o clube ficaria sem retrato.
  Future<Result<List<SnapshotTarget>>> plan() async {
    final List<Club> clubs;
    switch (await _directory.allClubs()) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        clubs = value;
    }
    final current = LionsYear.fromDate(_now()).startYear;
    final targets = <SnapshotTarget>[];
    for (final club in clubs) {
      switch (await _club.yearsWithActivity(club.id)) {
        case Failed(:final failure):
          targets.add(SnapshotTarget(club: club, years: const [], failure: failure));
        case Success(:final value):
          targets.add(
            SnapshotTarget(
              club: club,
              years: LionsYear.distinctDescending([...value.map((year) => year.startYear), current]),
            ),
          );
      }
    }
    return Result.success(targets);
  }

  /// Publica cada ano de cada alvo pronto, um par de cada vez. Falha num par
  /// não interrompe os seguintes.
  Future<List<SnapshotOutcome>> publishAll(List<SnapshotTarget> targets) async {
    final outcomes = <SnapshotOutcome>[];
    for (final target in targets.where((item) => item.isReady)) {
      for (final year in target.years) {
        final result = await _publish.call(target.club, year);
        outcomes.add(SnapshotOutcome(club: target.club, year: year, failure: result.failureOrNull));
      }
    }
    return outcomes;
  }

  /// Confere, sem login e pelo slug, o que a página pública encontra.
  Future<List<SnapshotVerification>> verify(List<SnapshotTarget> targets) async {
    final items = <SnapshotVerification>[];
    for (final target in targets.where((item) => item.isReady)) {
      final club = target.club;
      final found = await _publicView.publicClub(club.slug);
      if (found case Failed(:final failure)) {
        items.add(SnapshotVerification(club: club, check: SnapshotCheck.failed, failure: failure));
        continue;
      }
      final present = found.valueOrNull != null;
      if (club.blockedAt != null) {
        items.add(
          SnapshotVerification(
            club: club,
            check: present ? SnapshotCheck.visibleWhileBlocked : SnapshotCheck.hiddenBlocked,
          ),
        );
        continue;
      }
      if (!present) {
        items.add(SnapshotVerification(club: club, check: SnapshotCheck.missingClub));
        continue;
      }
      for (final year in target.years) {
        final result = await _publicView.publicYear(club.slug, year);
        final check = switch (result) {
          Failed() => SnapshotCheck.failed,
          Success(:final value) => value == null ? SnapshotCheck.missingYear : SnapshotCheck.visible,
        };
        items.add(SnapshotVerification(club: club, year: year, check: check, failure: result.failureOrNull));
      }
    }
    return items;
  }
}
