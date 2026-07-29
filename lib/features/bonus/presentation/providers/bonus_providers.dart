import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/bonus/data/bonus_data.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/domain/usecases/create_bonus_entries.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bonus_providers.g.dart';

@Riverpod(keepAlive: true)
BonusRemoteDataSource bonusRemoteDataSource(Ref ref) =>
    BonusRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
BonusReasonRepository bonusReasonRepository(Ref ref) =>
    BonusReasonRepositoryImpl(ref.watch(bonusRemoteDataSourceProvider));

@Riverpod(keepAlive: true)
BonusEntryRepository bonusEntryRepository(Ref ref) =>
    BonusEntryRepositoryImpl(ref.watch(bonusRemoteDataSourceProvider));

@riverpod
CreateBonusEntries createBonusEntries(Ref ref) =>
    CreateBonusEntries(ref.watch(bonusEntryRepositoryProvider));

/// Motivos oferecidos — os que aparecem no lançamento.
@riverpod
Future<List<BonusReason>> offeredBonusReasons(Ref ref, String clubId) =>
    ref.watch(bonusReasonRepositoryProvider).list(clubId).unwrap();

/// Todos os motivos, inclusive os arquivados — para a tela de manutenção.
@riverpod
Future<List<BonusReason>> allBonusReasons(Ref ref, String clubId) => ref
    .watch(bonusReasonRepositoryProvider)
    .list(clubId, onlyOffered: false)
    .unwrap();

@riverpod
Future<List<BonusEntry>> clubBonusEntries(
  Ref ref,
  String clubId,
  LionsYear year,
) => ref.watch(bonusEntryRepositoryProvider).listByYear(clubId, year).unwrap();
