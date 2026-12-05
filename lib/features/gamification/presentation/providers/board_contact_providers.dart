import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/gamification/data/datasources/board_contact_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/board_contact_repository_impl.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/board_contact_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'board_contact_providers.g.dart';

@Riverpod(keepAlive: true)
BoardContactRemoteDataSource boardContactRemoteDataSource(Ref ref) =>
    BoardContactRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
BoardContactRepository boardContactRepository(Ref ref) =>
    BoardContactRepositoryImpl(ref.watch(boardContactRemoteDataSourceProvider));

/// The board of the year of the signed-in member's club who has a WhatsApp.
// REQ-087
@riverpod
Future<List<BoardContact>> boardContacts(Ref ref) async =>
    (await ref.watch(boardContactRepositoryProvider).ofMyClub()).unwrap();
