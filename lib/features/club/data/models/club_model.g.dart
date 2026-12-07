// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'club_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClubModel _$ClubModelFromJson(Map<String, dynamic> json) => ClubModel(
  id: json['id'] as String,
  name: json['name'] as String,
  city: json['city'] as String,
  state: json['state'] as String,
  division: json['division'] as String,
  district: json['district'] as String,
  cnpj: json['cnpj'] as String,
  address: json['address'] as String,
  presidentName: json['president_name'] as String,
  presidentWhatsapp: json['president_whatsapp'] as String,
  secretaryName: json['secretary_name'] as String,
  secretaryWhatsapp: json['secretary_whatsapp'] as String,
  slug: json['slug'] as String,
  blockedAt: json['blocked_at'] == null
      ? null
      : DateTime.parse(json['blocked_at'] as String),
  timeZone: json['time_zone'] == null
      ? ClubTimeZone.saoPaulo
      : _timeZoneFromApi(json['time_zone'] as String?),
);

Map<String, dynamic> _$ClubModelToJson(ClubModel instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'city': instance.city,
  'state': instance.state,
  'division': instance.division,
  'district': instance.district,
  'cnpj': instance.cnpj,
  'address': instance.address,
  'president_name': instance.presidentName,
  'president_whatsapp': instance.presidentWhatsapp,
  'secretary_name': instance.secretaryName,
  'secretary_whatsapp': instance.secretaryWhatsapp,
  'slug': instance.slug,
  'blocked_at': instance.blockedAt?.toIso8601String(),
  'time_zone': _timeZoneToApi(instance.timeZone),
};
