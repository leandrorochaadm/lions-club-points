import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/location/data/models/via_cep_address_model.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

void main() {
  group('ViaCepAddressModel', () {
    // REQ-101: uf is the state code, localidade is the city name and ibge is the IBGE code; other fields are ignored
    test('should map uf, localidade and ibge to the city', () {
      final model = ViaCepAddressModel.fromJson(const <String, dynamic>{
        'cep': '01001-000',
        'logradouro': 'Praça da Sé',
        'bairro': 'Sé',
        'uf': 'SP',
        'localidade': 'São Paulo',
        'ibge': '3550308',
      });

      expect(model.toEntity(), const City(ibgeCode: '3550308', name: 'São Paulo', stateCode: 'SP'));
    });
  });
}
