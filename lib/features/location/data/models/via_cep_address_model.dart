import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

part 'via_cep_address_model.g.dart';

// REQ-101: ViaCEP response; extra fields are ignored.
@JsonSerializable(createToJson: false)
class ViaCepAddressModel {
  const ViaCepAddressModel({required this.stateCode, required this.city, required this.ibgeCode});

  factory ViaCepAddressModel.fromJson(Map<String, dynamic> json) => _$ViaCepAddressModelFromJson(json);

  @JsonKey(name: 'uf')
  final String stateCode;

  @JsonKey(name: 'localidade')
  final String city;

  @JsonKey(name: 'ibge')
  final String ibgeCode;

  City toEntity() => City(ibgeCode: ibgeCode, name: city, stateCode: stateCode);
}
