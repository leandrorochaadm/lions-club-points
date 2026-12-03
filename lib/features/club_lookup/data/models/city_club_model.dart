import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';

part 'city_club_model.g.dart';

/// A row returned by the `clubs_in_city` database function.
@JsonSerializable(createToJson: false)
class CityClubModel extends Equatable {
  const CityClubModel({required this.id, required this.name});

  factory CityClubModel.fromJson(Map<String, dynamic> json) => _$CityClubModelFromJson(json);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];

  CityClub toEntity() => CityClub(id: id, name: name);
}
