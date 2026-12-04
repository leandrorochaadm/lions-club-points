import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

part 'club_model.g.dart';

/// Linha da tabela `club`.
///
/// `fieldRename: snake` faz a ponte camelCase ↔ snake_case do Postgres. O
/// gerador **não** protege contra nome de coluna errado — ele gera a partir da
/// anotação escrita aqui. Essa proteção vem dos testes de leitura e escrita
/// contra o esquema real.
@JsonSerializable(fieldRename: FieldRename.snake)
class ClubModel {
  const ClubModel({
    required this.id,
    required this.name,
    required this.city,
    required this.state,
    required this.division,
    required this.district,
    required this.cnpj,
    required this.address,
    required this.presidentName,
    required this.presidentWhatsapp,
    required this.secretaryName,
    required this.secretaryWhatsapp,
    required this.slug,
    this.blockedAt,
    this.timeZone = ClubTimeZone.saoPaulo,
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) => _$ClubModelFromJson(json);

  /// Monta o corpo do cadastro. Sem `id`: quem gera é o banco.
  ///
  /// **Os quatro campos de pessoa nascem vazios**, e não é omissão: quem os
  /// preenche é o banco, a partir da linha do convite que o fundador
  /// reivindicou. O par do cargo dele sai preenchido no `insert`; o do outro
  /// cargo, quando o convite de parceiro for aceito.
  factory ClubModel.fromDraft(ClubDraft draft, String slug) => ClubModel(
    id: '',
    name: draft.name,
    city: draft.city,
    state: draft.state,
    division: draft.division,
    district: draft.district,
    cnpj: draft.cnpj,
    address: draft.address,
    presidentName: '',
    presidentWhatsapp: '',
    secretaryName: '',
    secretaryWhatsapp: '',
    slug: slug,
  );

  final String id;
  final String name;
  final String city;
  final String state;
  final String division;
  final String district;
  final String cnpj;
  final String address;
  final String presidentName;
  final String presidentWhatsapp;
  final String secretaryName;
  final String secretaryWhatsapp;
  final String slug;
  final DateTime? blockedAt;

  @JsonKey(fromJson: _timeZoneFromApi, toJson: _timeZoneToApi)
  final ClubTimeZone timeZone;

  Map<String, dynamic> toJson() => _$ClubModelToJson(this);

  /// Corpo do `insert`, sem as colunas que o banco preenche.
  Map<String, dynamic> toInsertJson() => toJson()
    ..remove('id')
    ..remove('blocked_at')
    ..remove('time_zone');

  Club toEntity() => Club(
    id: id,
    name: name,
    city: city,
    state: state,
    division: division,
    district: district,
    cnpj: cnpj,
    address: address,
    presidentName: presidentName,
    presidentWhatsApp: presidentWhatsapp,
    secretaryName: secretaryName,
    secretaryWhatsApp: secretaryWhatsapp,
    slug: slug,
    blockedAt: blockedAt,
    timeZone: timeZone,
  );
}

/// A row without the column (`public_club`) counts the default time zone.
ClubTimeZone _timeZoneFromApi(String? value) => value == null ? ClubTimeZone.saoPaulo : ClubTimeZone.fromApi(value);

String _timeZoneToApi(ClubTimeZone value) => value.apiValue;
