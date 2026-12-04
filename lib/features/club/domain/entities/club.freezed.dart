// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Club {

 String get id; String get name; String get city; String get state; String get division; String get district;/// Só dígitos. A máscara é assunto da tela.
 String get cnpj; String get address; String get presidentName; String get presidentWhatsApp; String get secretaryName; String get secretaryWhatsApp;/// Endereço legível e não-enumerável do ranking: `modelo-7k2m`.
/// Imutável — o link divulgado nunca muda.
 String get slug;/// Preenchido quando o administrador da plataforma bloqueia o clube.
 DateTime? get blockedAt;/// Horário do clube: conta todo prazo e todo horário (REQ-073). Calculado pelo banco.
 ClubTimeZone get timeZone;
/// Create a copy of Club
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClubCopyWith<Club> get copyWith => _$ClubCopyWithImpl<Club>(this as Club, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Club&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.division, division) || other.division == division)&&(identical(other.district, district) || other.district == district)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.address, address) || other.address == address)&&(identical(other.presidentName, presidentName) || other.presidentName == presidentName)&&(identical(other.presidentWhatsApp, presidentWhatsApp) || other.presidentWhatsApp == presidentWhatsApp)&&(identical(other.secretaryName, secretaryName) || other.secretaryName == secretaryName)&&(identical(other.secretaryWhatsApp, secretaryWhatsApp) || other.secretaryWhatsApp == secretaryWhatsApp)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.blockedAt, blockedAt) || other.blockedAt == blockedAt)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,city,state,division,district,cnpj,address,presidentName,presidentWhatsApp,secretaryName,secretaryWhatsApp,slug,blockedAt,timeZone);

@override
String toString() {
  return 'Club(id: $id, name: $name, city: $city, state: $state, division: $division, district: $district, cnpj: $cnpj, address: $address, presidentName: $presidentName, presidentWhatsApp: $presidentWhatsApp, secretaryName: $secretaryName, secretaryWhatsApp: $secretaryWhatsApp, slug: $slug, blockedAt: $blockedAt, timeZone: $timeZone)';
}


}

/// @nodoc
abstract mixin class $ClubCopyWith<$Res>  {
  factory $ClubCopyWith(Club value, $Res Function(Club) _then) = _$ClubCopyWithImpl;
@useResult
$Res call({
 String id, String name, String city, String state, String division, String district, String cnpj, String address, String presidentName, String presidentWhatsApp, String secretaryName, String secretaryWhatsApp, String slug, DateTime? blockedAt, ClubTimeZone timeZone
});




}
/// @nodoc
class _$ClubCopyWithImpl<$Res>
    implements $ClubCopyWith<$Res> {
  _$ClubCopyWithImpl(this._self, this._then);

  final Club _self;
  final $Res Function(Club) _then;

/// Create a copy of Club
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? city = null,Object? state = null,Object? division = null,Object? district = null,Object? cnpj = null,Object? address = null,Object? presidentName = null,Object? presidentWhatsApp = null,Object? secretaryName = null,Object? secretaryWhatsApp = null,Object? slug = null,Object? blockedAt = freezed,Object? timeZone = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,division: null == division ? _self.division : division // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,cnpj: null == cnpj ? _self.cnpj : cnpj // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,presidentName: null == presidentName ? _self.presidentName : presidentName // ignore: cast_nullable_to_non_nullable
as String,presidentWhatsApp: null == presidentWhatsApp ? _self.presidentWhatsApp : presidentWhatsApp // ignore: cast_nullable_to_non_nullable
as String,secretaryName: null == secretaryName ? _self.secretaryName : secretaryName // ignore: cast_nullable_to_non_nullable
as String,secretaryWhatsApp: null == secretaryWhatsApp ? _self.secretaryWhatsApp : secretaryWhatsApp // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,blockedAt: freezed == blockedAt ? _self.blockedAt : blockedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as ClubTimeZone,
  ));
}

}


/// Adds pattern-matching-related methods to [Club].
extension ClubPatterns on Club {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Club value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Club() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Club value)  $default,){
final _that = this;
switch (_that) {
case _Club():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Club value)?  $default,){
final _that = this;
switch (_that) {
case _Club() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp,  String slug,  DateTime? blockedAt,  ClubTimeZone timeZone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Club() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp,_that.slug,_that.blockedAt,_that.timeZone);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp,  String slug,  DateTime? blockedAt,  ClubTimeZone timeZone)  $default,) {final _that = this;
switch (_that) {
case _Club():
return $default(_that.id,_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp,_that.slug,_that.blockedAt,_that.timeZone);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp,  String slug,  DateTime? blockedAt,  ClubTimeZone timeZone)?  $default,) {final _that = this;
switch (_that) {
case _Club() when $default != null:
return $default(_that.id,_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp,_that.slug,_that.blockedAt,_that.timeZone);case _:
  return null;

}
}

}

/// @nodoc


class _Club extends Club {
  const _Club({required this.id, required this.name, required this.city, required this.state, required this.division, required this.district, required this.cnpj, required this.address, required this.presidentName, required this.presidentWhatsApp, required this.secretaryName, required this.secretaryWhatsApp, required this.slug, this.blockedAt, this.timeZone = ClubTimeZone.saoPaulo}): super._();
  

@override final  String id;
@override final  String name;
@override final  String city;
@override final  String state;
@override final  String division;
@override final  String district;
/// Só dígitos. A máscara é assunto da tela.
@override final  String cnpj;
@override final  String address;
@override final  String presidentName;
@override final  String presidentWhatsApp;
@override final  String secretaryName;
@override final  String secretaryWhatsApp;
/// Endereço legível e não-enumerável do ranking: `modelo-7k2m`.
/// Imutável — o link divulgado nunca muda.
@override final  String slug;
/// Preenchido quando o administrador da plataforma bloqueia o clube.
@override final  DateTime? blockedAt;
/// Horário do clube: conta todo prazo e todo horário (REQ-073). Calculado pelo banco.
@override@JsonKey() final  ClubTimeZone timeZone;

/// Create a copy of Club
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClubCopyWith<_Club> get copyWith => __$ClubCopyWithImpl<_Club>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Club&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.division, division) || other.division == division)&&(identical(other.district, district) || other.district == district)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.address, address) || other.address == address)&&(identical(other.presidentName, presidentName) || other.presidentName == presidentName)&&(identical(other.presidentWhatsApp, presidentWhatsApp) || other.presidentWhatsApp == presidentWhatsApp)&&(identical(other.secretaryName, secretaryName) || other.secretaryName == secretaryName)&&(identical(other.secretaryWhatsApp, secretaryWhatsApp) || other.secretaryWhatsApp == secretaryWhatsApp)&&(identical(other.slug, slug) || other.slug == slug)&&(identical(other.blockedAt, blockedAt) || other.blockedAt == blockedAt)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,city,state,division,district,cnpj,address,presidentName,presidentWhatsApp,secretaryName,secretaryWhatsApp,slug,blockedAt,timeZone);

@override
String toString() {
  return 'Club(id: $id, name: $name, city: $city, state: $state, division: $division, district: $district, cnpj: $cnpj, address: $address, presidentName: $presidentName, presidentWhatsApp: $presidentWhatsApp, secretaryName: $secretaryName, secretaryWhatsApp: $secretaryWhatsApp, slug: $slug, blockedAt: $blockedAt, timeZone: $timeZone)';
}


}

/// @nodoc
abstract mixin class _$ClubCopyWith<$Res> implements $ClubCopyWith<$Res> {
  factory _$ClubCopyWith(_Club value, $Res Function(_Club) _then) = __$ClubCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String city, String state, String division, String district, String cnpj, String address, String presidentName, String presidentWhatsApp, String secretaryName, String secretaryWhatsApp, String slug, DateTime? blockedAt, ClubTimeZone timeZone
});




}
/// @nodoc
class __$ClubCopyWithImpl<$Res>
    implements _$ClubCopyWith<$Res> {
  __$ClubCopyWithImpl(this._self, this._then);

  final _Club _self;
  final $Res Function(_Club) _then;

/// Create a copy of Club
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? city = null,Object? state = null,Object? division = null,Object? district = null,Object? cnpj = null,Object? address = null,Object? presidentName = null,Object? presidentWhatsApp = null,Object? secretaryName = null,Object? secretaryWhatsApp = null,Object? slug = null,Object? blockedAt = freezed,Object? timeZone = null,}) {
  return _then(_Club(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,division: null == division ? _self.division : division // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,cnpj: null == cnpj ? _self.cnpj : cnpj // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,presidentName: null == presidentName ? _self.presidentName : presidentName // ignore: cast_nullable_to_non_nullable
as String,presidentWhatsApp: null == presidentWhatsApp ? _self.presidentWhatsApp : presidentWhatsApp // ignore: cast_nullable_to_non_nullable
as String,secretaryName: null == secretaryName ? _self.secretaryName : secretaryName // ignore: cast_nullable_to_non_nullable
as String,secretaryWhatsApp: null == secretaryWhatsApp ? _self.secretaryWhatsApp : secretaryWhatsApp // ignore: cast_nullable_to_non_nullable
as String,slug: null == slug ? _self.slug : slug // ignore: cast_nullable_to_non_nullable
as String,blockedAt: freezed == blockedAt ? _self.blockedAt : blockedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as ClubTimeZone,
  ));
}


}

// dart format on
