import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';

const _club = Club(
  id: 'c1',
  name: 'Lions X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-x',
);
const _year = LionsYear(2026);

class _Port implements PublicSnapshotPublisher, PublicSnapshotEnsurer {
  final calls = <(String, LionsYear)>[];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year));
    return const Result.success(null);
  }

  @override
  Future<Result<void>> ensure(Club club, LionsYear year) => call(club, year);
}

void main() {
  late _Port port;
  late int loads;
  late List<Object> reported;
  final previous = reportUnexpected;

  setUp(() {
    port = _Port();
    loads = 0;
    reported = [];
    reportUnexpected = (error, stack) => reported.add(error);
  });
  tearDown(() => reportUnexpected = previous);

  Future<Result<Club>> Function() loader(Result<Club> result) => () async {
    loads++;
    return result;
  };

  test('should not load club without port', () async {
    await PublicSnapshotRefresh.runForClub(
      null,
      loadClub: loader(const Result.success(_club)),
      clubId: 'c1',
      years: [_year],
    );
    await PublicSnapshotRefresh.ensure(
      null,
      loadClub: loader(const Result.success(_club)),
      clubId: 'c1',
      year: _year,
    );

    expect(loads, 0);
  });

  test('should skip on club failure or mismatch', () async {
    for (final result in [
      const Result<Club>.failure(NetworkFailure()),
      Result<Club>.success(_club.copyWith(id: 'c2')),
    ]) {
      await PublicSnapshotRefresh.runForClub(port, loadClub: loader(result), clubId: 'c1', years: [_year]);
      await PublicSnapshotRefresh.ensure(port, loadClub: loader(result), clubId: 'c1', year: _year);
    }

    expect(port.calls, isEmpty);
  });

  test('should report thrown club read', () async {
    Future<Result<Club>> boom() async => throw StateError('boom');

    await PublicSnapshotRefresh.runForClub(port, loadClub: boom, clubId: 'c1', years: [_year]);
    await PublicSnapshotRefresh.ensure(port, loadClub: boom, clubId: 'c1', year: _year);

    expect(reported, hasLength(2));
    expect(port.calls, isEmpty);
  });

  test('should publish or ensure with loaded club', () async {
    await PublicSnapshotRefresh.runForClub(
      port,
      loadClub: loader(const Result.success(_club)),
      clubId: 'c1',
      years: [_year, const LionsYear(2025)],
    );
    expect(port.calls, [('c1', _year), ('c1', const LionsYear(2025))]);

    port.calls.clear();
    await PublicSnapshotRefresh.ensure(
      port,
      loadClub: loader(const Result.success(_club)),
      clubId: 'c1',
      year: _year,
    );
    expect(port.calls, [('c1', _year)]);
  });
}
