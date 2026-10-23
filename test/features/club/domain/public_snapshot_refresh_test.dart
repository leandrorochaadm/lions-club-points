import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';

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
  slug: 'modelo-7k2m',
);

class _Publisher implements PublicSnapshotPublisher {
  _Publisher({this.failFirst = false, this.throwFirst = false});

  final bool failFirst;
  final bool throwFirst;
  final List<int> years = [];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    years.add(year.startYear);
    if (years.length == 1 && throwFirst) throw StateError('boom');
    if (years.length == 1 && failFirst) return const Result<void>.failure(NetworkFailure());
    return const Result<void>.success(null);
  }
}

void main() {
  tearDown(() => reportUnexpected = null);

  test('should do nothing without publisher', () async {
    await PublicSnapshotRefresh.run(null, club: _club, years: const [LionsYear(2026)]);
  });

  test('should do nothing without years', () async {
    final publisher = _Publisher();
    await PublicSnapshotRefresh.run(publisher, club: _club, years: const []);
    expect(publisher.years, isEmpty);
  });

  test('should ignore Failed and keep going', () async {
    final publisher = _Publisher(failFirst: true);
    await PublicSnapshotRefresh.run(publisher, club: _club, years: const [LionsYear(2026), LionsYear(2025)]);
    expect(publisher.years, [2026, 2025]);
  });

  test('should report thrown error and not rethrow', () async {
    final reported = <Object>[];
    reportUnexpected = (error, stack) => reported.add(error);
    final publisher = _Publisher(throwFirst: true);
    await PublicSnapshotRefresh.run(publisher, club: _club, years: const [LionsYear(2026)]);
    expect(reported, hasLength(1));
  });

  test('should publish next year after a failure', () async {
    reportUnexpected = (error, stack) {};
    final publisher = _Publisher(throwFirst: true);
    await PublicSnapshotRefresh.run(publisher, club: _club, years: const [LionsYear(2026), LionsYear(2025)]);
    expect(publisher.years, [2026, 2025]);
  });

  test('should publish each year once in order', () async {
    final publisher = _Publisher();
    await PublicSnapshotRefresh.run(
      publisher,
      club: _club,
      years: const [LionsYear(2026), LionsYear(2026), LionsYear(2025)],
    );
    expect(publisher.years, [2026, 2025]);
  });
}
