import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// "Nova reunião" shortcut: the board picks the activity type and today's
/// activity is registered, without leaving the home screen (REQ-060).
///
/// The screen uses [offeredTypes] and [forType]. [call] is legacy, with no
/// caller in `lib/`: it picks the default type by itself.
class StartQuickMeeting {
  const StartQuickMeeting(this._types, this._activities);

  /// Tipo usado quando existe. É o padrão criado junto com o clube.
  static const String defaultTypeName = 'Reunião ordinária';

  final ActivityTypeRepository _types;
  final ActivityRepository _activities;

  Future<Result<Activity>> call({
    required String clubId,
    required DateTime today,
  }) async {
    final types = await _types.list(clubId);
    return switch (types) {
      Failed(:final failure) => Result<Activity>.failure(failure),
      Success(:final value) => _create(clubId, today, value),
    };
  }

  // REQ-060
  Future<Result<List<ActivityType>>> offeredTypes(String clubId) async {
    final types = await _types.list(clubId);
    switch (types) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        final offered = ActivityType.sortedByName(value.where((type) => type.isOffered));
        if (offered.isEmpty) return const Result.failure(ValidationFailure(S.quickMeetingNoType));
        return Result.success(offered);
    }
  }

  // REQ-060
  Future<Result<Activity>> forType({
    required String clubId,
    required ActivityType type,
    required DateTime now,
    required ClubTimeZone timeZone,
  }) => _register(
    clubId: clubId,
    type: type,
    // REQ-073: today is the club's day, not the device's.
    date: timeZone.localDateOf(now),
  );

  Future<Result<Activity>> _register({required String clubId, required ActivityType type, required DateTime date}) =>
      _activities.create(
        clubId: clubId,
        activityTypeId: type.id,
        name: type.name,
        date: date,
        points: type.defaultPoints,
      );

  Future<Result<Activity>> _create(
    String clubId,
    DateTime today,
    List<ActivityType> types,
  ) {
    final type = _defaultType(types);
    if (type == null) {
      // Clube sem nenhum tipo oferecido: não dá para criar a reunião sem
      // inventar um valor de pontos, e inventar seria decidir no lugar do
      // clube.
      return Future.value(
        const Result<Activity>.failure(ValidationFailure(S.quickMeetingNoType)),
      );
    }

    return _register(clubId: clubId, type: type, date: DateTime(today.year, today.month, today.day));
  }

  /// A reunião ordinária, quando o clube a mantém; senão, o primeiro tipo
  /// oferecido — o clube pode ter renomeado tudo.
  ActivityType? _defaultType(List<ActivityType> types) {
    final offered = types.where((type) => type.isOffered).toList();
    if (offered.isEmpty) return null;
    return offered.firstWhere(
      (type) => type.name.toLowerCase() == defaultTypeName.toLowerCase(),
      orElse: () => offered.first,
    );
  }
}
