import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';

/// Pede a publicação da cópia da página pública de um clube num ano.
///
/// Antes a página pública lia o banco ao vivo; agora lê uma cópia que o app
/// publica depois de cada escrita. Os usecases de escrita dependem desta porta,
/// e não do usecase de ranking, para não fechar um ciclo entre features.
abstract interface class PublicSnapshotPublisher {
  Future<Result<void>> call(Club club, LionsYear year);
}

/// Garante que o ano tenha cópia publicada, publicando só se ainda não houver.
abstract interface class PublicSnapshotEnsurer {
  Future<Result<void>> ensure(Club club, LionsYear year);
}

/// Publica depois de uma escrita sem nunca desfazê-la nem reprová-la.
abstract final class PublicSnapshotRefresh {
  /// Publica cada ano, um por vez, na ordem recebida e sem repetir.
  ///
  /// Os anos gravam o mesmo `public_club`, e em paralelo disputariam o registro.
  /// `Failed` é ignorado (o inesperado já foi ao Sentry pela camada de dados), e
  /// uma exceção vai para `reportUnexpected`. Nunca relança: a escrita de origem
  /// já aconteceu, e uma falha aqui faria o secretário repetir o envio.
  static Future<void> run(
    PublicSnapshotPublisher? publisher, {
    required Club club,
    required Iterable<LionsYear> years,
  }) async {
    if (publisher == null) return;
    final unique = <LionsYear>[];
    for (final year in years) {
      if (!unique.contains(year)) unique.add(year);
    }
    for (final year in unique) {
      try {
        await publisher(club, year);
      } catch (error, stack) {
        reportUnexpected?.call(error, stack);
      }
    }
  }

  /// Como [run], para quem só tem o id do clube na assinatura (que não pode
  /// mudar). O clube só é lido quando há publicador.
  ///
  /// Falha na leitura ou clube de outro id (a sessão está em outro clube): não
  /// publica. Exceção na leitura vai para `reportUnexpected`, sem relançar.
  static Future<void> runForClub(
    PublicSnapshotPublisher? publisher, {
    required Future<Result<Club>> Function() loadClub,
    required String clubId,
    required Iterable<LionsYear> years,
  }) async {
    if (publisher == null) return;
    final Club club;
    try {
      switch (await loadClub()) {
        case Failed():
          return;
        case Success(:final value):
          if (value.id != clubId) return;
          club = value;
      }
    } catch (error, stack) {
      reportUnexpected?.call(error, stack);
      return;
    }
    await run(publisher, club: club, years: years);
  }

  /// Como [runForClub], mas chama [PublicSnapshotEnsurer.ensure]. `Failed` é
  /// ignorado e exceção vai para `reportUnexpected`; nunca relança.
  static Future<void> ensure(
    PublicSnapshotEnsurer? ensurer, {
    required Future<Result<Club>> Function() loadClub,
    required String clubId,
    required LionsYear year,
  }) async {
    if (ensurer == null) return;
    try {
      switch (await loadClub()) {
        case Failed():
          return;
        case Success(:final value):
          if (value.id != clubId) return;
          await ensurer.ensure(value, year);
      }
    } catch (error, stack) {
      reportUnexpected?.call(error, stack);
    }
  }
}
