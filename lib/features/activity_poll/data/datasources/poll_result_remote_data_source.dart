import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/models/poll_result_entry_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the poll answers of every active member, for the board.
class PollResultRemoteDataSource with RemoteDataSource {
  PollResultRemoteDataSource(this._client);

  static const String resultFunction = 'activity_poll_result';
  static const String markFunction = 'mark_poll_response';
  static const String activityIdParam = 'p_activity_id';
  static const String memberIdParam = 'p_member_id';
  static const String choicesParam = 'p_choices';
  static const String guestCountParam = 'p_guest_count';
  static const String markedResult = 'marked';

  final SupabaseClient _client;

  // REQ-067
  Future<List<PollResultEntry>> ofActivity(String activityId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(resultFunction, params: {activityIdParam: activityId});
    return [for (final row in rows) PollResultEntryModel.fromJson(row as Map<String, dynamic>).toEntity()];
  });

  // REQ-069
  Future<PollAnswerError?> mark({
    required String activityId,
    required String memberId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) => run(() async {
    final result = await _client.rpc<String>(
      markFunction,
      params: {
        activityIdParam: activityId,
        memberIdParam: memberId,
        choicesParam: {for (final MapEntry(:key, :value) in choices.entries) _date(key): value.apiValue},
        guestCountParam: guestCount,
      },
    );
    return result == markedResult ? null : PollAnswerError.fromApi(result);
  });

  /// `yyyy-MM-dd`, without time or time zone.
  static String _date(DateTime day) => day.toIso8601String().substring(0, 10);
}
