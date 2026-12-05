import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/models/poll_response_model.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the poll answers of the signed-in member.
class PollResponseRemoteDataSource with RemoteDataSource {
  PollResponseRemoteDataSource(this._client);

  static const String answerFunction = 'answer_activity_poll';
  static const String mineFunction = 'my_poll_response';
  static const String activityIdParam = 'p_activity_id';
  static const String choicesParam = 'p_choices';
  static const String guestCountParam = 'p_guest_count';
  static const String answeredResult = 'answered';

  final SupabaseClient _client;

  // REQ-062
  Future<PollAnswerError?> answer({
    required String activityId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) => run(() async {
    final result = await _client.rpc<String>(
      answerFunction,
      params: {
        activityIdParam: activityId,
        choicesParam: {for (final MapEntry(:key, :value) in choices.entries) _date(key): value.apiValue},
        guestCountParam: guestCount,
      },
    );
    return result == answeredResult ? null : PollAnswerError.fromApi(result);
  });

  // REQ-062
  Future<PollResponse?> mine(String activityId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(mineFunction, params: {activityIdParam: activityId});
    return rows.isEmpty ? null : PollResponseModel.fromJson(rows.first as Map<String, dynamic>).toEntity();
  });

  /// `yyyy-MM-dd`, without time or time zone.
  static String _date(DateTime day) => day.toIso8601String().substring(0, 10);
}
