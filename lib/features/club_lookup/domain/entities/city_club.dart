import 'package:freezed_annotation/freezed_annotation.dart';

part 'city_club.freezed.dart';

/// A club as listed in a city: only what is needed to choose it.
@freezed
abstract class CityClub with _$CityClub {
  const factory CityClub({required String id, required String name}) = _CityClub;
}
