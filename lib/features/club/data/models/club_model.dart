import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

part 'club_model.g.dart';

/// Registro de `club`.
///
/// `fromJson`/`toJson` são o formato legado (legado da migração); `fromRecord` é a
/// leitura do PocketBase.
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
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) => _$ClubModelFromJson(json);

  factory ClubModel.fromRecord(RecordModel record) {
    String text(String field) => record.get<String>(field, '');
    return ClubModel(
      id: record.id,
      name: text(PbFields.name),
      city: text(PbFields.city),
      state: text(PbFields.state),
      division: text(PbFields.division),
      district: text(PbFields.district),
      cnpj: text(PbFields.cnpj),
      address: text(PbFields.address),
      presidentName: text(PbFields.presidentName),
      presidentWhatsapp: text(PbFields.presidentWhatsapp),
      secretaryName: text(PbFields.secretaryName),
      secretaryWhatsapp: text(PbFields.secretaryWhatsapp),
      slug: text(PbFields.slug),
      blockedAt: PbDate.parseInstant(text(PbFields.blockedAt)),
    );
  }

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

  Map<String, dynamic> toJson() => _$ClubModelToJson(this);

  /// Corpo do `insert`, sem as colunas que o banco preenche.
  Map<String, dynamic> toInsertJson() => toJson()
    ..remove('id')
    ..remove('blocked_at');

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
  );
}
