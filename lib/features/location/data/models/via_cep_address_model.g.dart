// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'via_cep_address_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ViaCepAddressModel _$ViaCepAddressModelFromJson(Map<String, dynamic> json) =>
    ViaCepAddressModel(
      stateCode: json['uf'] as String,
      city: json['localidade'] as String,
      ibgeCode: json['ibge'] as String,
    );
