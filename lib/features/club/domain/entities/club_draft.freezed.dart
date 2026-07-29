// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'club_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ClubDraft {

 String get name; String get city; String get state; String get division; String get district; String get cnpj; String get address; String get presidentName; String get presidentWhatsApp; String get secretaryName; String get secretaryWhatsApp;
/// Create a copy of ClubDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClubDraftCopyWith<ClubDraft> get copyWith => _$ClubDraftCopyWithImpl<ClubDraft>(this as ClubDraft, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClubDraft&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.division, division) || other.division == division)&&(identical(other.district, district) || other.district == district)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.address, address) || other.address == address)&&(identical(other.presidentName, presidentName) || other.presidentName == presidentName)&&(identical(other.presidentWhatsApp, presidentWhatsApp) || other.presidentWhatsApp == presidentWhatsApp)&&(identical(other.secretaryName, secretaryName) || other.secretaryName == secretaryName)&&(identical(other.secretaryWhatsApp, secretaryWhatsApp) || other.secretaryWhatsApp == secretaryWhatsApp));
}


@override
int get hashCode => Object.hash(runtimeType,name,city,state,division,district,cnpj,address,presidentName,presidentWhatsApp,secretaryName,secretaryWhatsApp);

@override
String toString() {
  return 'ClubDraft(name: $name, city: $city, state: $state, division: $division, district: $district, cnpj: $cnpj, address: $address, presidentName: $presidentName, presidentWhatsApp: $presidentWhatsApp, secretaryName: $secretaryName, secretaryWhatsApp: $secretaryWhatsApp)';
}


}

/// @nodoc
abstract mixin class $ClubDraftCopyWith<$Res>  {
  factory $ClubDraftCopyWith(ClubDraft value, $Res Function(ClubDraft) _then) = _$ClubDraftCopyWithImpl;
@useResult
$Res call({
 String name, String city, String state, String division, String district, String cnpj, String address, String presidentName, String presidentWhatsApp, String secretaryName, String secretaryWhatsApp
});




}
/// @nodoc
class _$ClubDraftCopyWithImpl<$Res>
    implements $ClubDraftCopyWith<$Res> {
  _$ClubDraftCopyWithImpl(this._self, this._then);

  final ClubDraft _self;
  final $Res Function(ClubDraft) _then;

/// Create a copy of ClubDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? city = null,Object? state = null,Object? division = null,Object? district = null,Object? cnpj = null,Object? address = null,Object? presidentName = null,Object? presidentWhatsApp = null,Object? secretaryName = null,Object? secretaryWhatsApp = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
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
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ClubDraft].
extension ClubDraftPatterns on ClubDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClubDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClubDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClubDraft value)  $default,){
final _that = this;
switch (_that) {
case _ClubDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClubDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ClubDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClubDraft() when $default != null:
return $default(_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp)  $default,) {final _that = this;
switch (_that) {
case _ClubDraft():
return $default(_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String city,  String state,  String division,  String district,  String cnpj,  String address,  String presidentName,  String presidentWhatsApp,  String secretaryName,  String secretaryWhatsApp)?  $default,) {final _that = this;
switch (_that) {
case _ClubDraft() when $default != null:
return $default(_that.name,_that.city,_that.state,_that.division,_that.district,_that.cnpj,_that.address,_that.presidentName,_that.presidentWhatsApp,_that.secretaryName,_that.secretaryWhatsApp);case _:
  return null;

}
}

}

/// @nodoc


class _ClubDraft extends ClubDraft {
  const _ClubDraft({required this.name, required this.city, required this.state, required this.division, required this.district, required this.cnpj, required this.address, required this.presidentName, required this.presidentWhatsApp, required this.secretaryName, required this.secretaryWhatsApp}): super._();
  

@override final  String name;
@override final  String city;
@override final  String state;
@override final  String division;
@override final  String district;
@override final  String cnpj;
@override final  String address;
@override final  String presidentName;
@override final  String presidentWhatsApp;
@override final  String secretaryName;
@override final  String secretaryWhatsApp;

/// Create a copy of ClubDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClubDraftCopyWith<_ClubDraft> get copyWith => __$ClubDraftCopyWithImpl<_ClubDraft>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClubDraft&&(identical(other.name, name) || other.name == name)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.division, division) || other.division == division)&&(identical(other.district, district) || other.district == district)&&(identical(other.cnpj, cnpj) || other.cnpj == cnpj)&&(identical(other.address, address) || other.address == address)&&(identical(other.presidentName, presidentName) || other.presidentName == presidentName)&&(identical(other.presidentWhatsApp, presidentWhatsApp) || other.presidentWhatsApp == presidentWhatsApp)&&(identical(other.secretaryName, secretaryName) || other.secretaryName == secretaryName)&&(identical(other.secretaryWhatsApp, secretaryWhatsApp) || other.secretaryWhatsApp == secretaryWhatsApp));
}


@override
int get hashCode => Object.hash(runtimeType,name,city,state,division,district,cnpj,address,presidentName,presidentWhatsApp,secretaryName,secretaryWhatsApp);

@override
String toString() {
  return 'ClubDraft(name: $name, city: $city, state: $state, division: $division, district: $district, cnpj: $cnpj, address: $address, presidentName: $presidentName, presidentWhatsApp: $presidentWhatsApp, secretaryName: $secretaryName, secretaryWhatsApp: $secretaryWhatsApp)';
}


}

/// @nodoc
abstract mixin class _$ClubDraftCopyWith<$Res> implements $ClubDraftCopyWith<$Res> {
  factory _$ClubDraftCopyWith(_ClubDraft value, $Res Function(_ClubDraft) _then) = __$ClubDraftCopyWithImpl;
@override @useResult
$Res call({
 String name, String city, String state, String division, String district, String cnpj, String address, String presidentName, String presidentWhatsApp, String secretaryName, String secretaryWhatsApp
});




}
/// @nodoc
class __$ClubDraftCopyWithImpl<$Res>
    implements _$ClubDraftCopyWith<$Res> {
  __$ClubDraftCopyWithImpl(this._self, this._then);

  final _ClubDraft _self;
  final $Res Function(_ClubDraft) _then;

/// Create a copy of ClubDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? city = null,Object? state = null,Object? division = null,Object? district = null,Object? cnpj = null,Object? address = null,Object? presidentName = null,Object? presidentWhatsApp = null,Object? secretaryName = null,Object? secretaryWhatsApp = null,}) {
  return _then(_ClubDraft(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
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
as String,
  ));
}


}

// dart format on
