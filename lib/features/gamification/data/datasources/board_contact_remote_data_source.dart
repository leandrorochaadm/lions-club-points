import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/models/board_contact_model.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the board contacts of the signed-in member's club.
class BoardContactRemoteDataSource with RemoteDataSource {
  BoardContactRemoteDataSource(this._client);

  static const String boardContactsFunction = 'club_board_contacts';

  final SupabaseClient _client;

  // REQ-087
  Future<List<BoardContact>> ofMyClub() => run(() async {
    final rows = await _client.rpc<List<dynamic>>(boardContactsFunction);
    return [for (final row in rows) BoardContactModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });
}
