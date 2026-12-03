import 'package:freezed_annotation/freezed_annotation.dart';

part 'city.freezed.dart';

/// Municipality, identified by its IBGE code.
@freezed
abstract class City with _$City {
  const factory City({required String ibgeCode, required String name, required String stateCode}) = _City;
}
